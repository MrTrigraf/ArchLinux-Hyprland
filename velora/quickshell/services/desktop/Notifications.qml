// Сервер уведомлений оболочки.
// Живые уведомления живут в памяти сервера; все записи сохраняются в JSON
// и переживают перезапуск оболочки.
// Карточки показывает лаунчер уведомлений внутри бара.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.theme

Singleton {
    id: root

    // Группы уведомлений: от группы зависят время показа и цвет
    readonly property int groupSimple: 0
    readonly property int groupSystem: 1
    readonly property int groupCritical: 2

    // Время показа по группам, мс. 0 — бар не закрывается сам
    readonly property int simpleDisplayTime: 5000
    readonly property int systemDisplayTime: 3000
    readonly property int criticalDisplayTime: 0

    // Категории Desktop Notifications Spec.
    // Это фиксированные префиксы спецификации, не список приложений.
    readonly property var systemCategoryPrefixes: [
        "device", "network", "system", "power", "hardware", "transfer", "mount"
    ]
    readonly property var simpleCategoryPrefixes: [
        "im", "email", "presence", "call"
    ]

    // Результаты асинхронной классификации: id -> { group, reason }
    property var classifications: ({})
    // Пересчёт биндингов после изменения classifications
    property int classificationRevision: 0

    // Очередь проверки /proc/<pid>/exe
    property var pidQueue: []
    property var activePidTask: null

    // sender-pid -> { group, reason, at }; TTL 30 секунд
    property var pidCache: ({})

    // exe path -> bool: есть ли для него desktop entry.
    // Сбрасывается при applicationsChanged.
    property var exeCache: ({})
    // Биндинг запускает загрузку DesktopEntries и держит список живым.
    // Без него applications.values может остаться пустым до открытия лаунчера.
    readonly property var desktopApplications: DesktopEntries.applications.values
    // desktop-entry id -> { group, reason }.
    // Сбрасывается при applicationsChanged.
    property var desktopCache: ({})

    // Не беспокоить: состояние переживает перезапуск, лежит в JSON.
    // Обычные уведомления не раскрывают бар и не звенят; critical проходит всегда.
    property bool doNotDisturb: state.doNotDisturb

    // Тишина для звука уведомлений: тоже в JSON
    property bool soundMuted: state.soundMuted

    // Живые уведомления сервера
    readonly property var live: server.trackedNotifications.values

    // Очередь показа: объекты Notification, новые первыми
    property var toasts: []

    // Что показывает лаунчер: только одно уведомление
    readonly property var current: root.toasts.length > 0 ? root.toasts[0] : null

    // Группа, цвет и время показа текущего уведомления
    readonly property int currentGroup: root.groupFor(root.current)
    readonly property color currentColor: root.colorForGroup(root.currentGroup)
    readonly property int currentDisplayTime: root.displayTimeFor(root.currentGroup)

    // Текущее уведомление критическое: рамка окна красная
    readonly property bool currentCritical: root.current !== null
        && root.current.urgency === NotificationUrgency.Critical

    // Записи прошлых и закрытых уведомлений
    readonly property var history: state.records

    // Сколько живых уведомлений держим максимум
    readonly property int maxLive: 25

    // Жёсткий предел critical: защита от бесконечного роста
    readonly property int maxCritical: 500

    // Сколько записей истории держим максимум
    readonly property int maxHistory: 200

    // Сколько тостов показываем одновременно
    readonly property int maxToasts: 4

    // Срок жизни каждого уведомления: id -> момент истечения, мс
    property var deadlines: ({})

    // Индекс записей истории: id уведомления -> uid записи.
    // Хранится и после закрытия уведомления: запись остаётся достижимой.
    property var historyIds: ({})

    // Момент последнего звука: троттлинг 1000 мс
    property double lastSoundAt: 0

    function categoryGroup(category) {
        const lower = String(category || "").toLowerCase();
        for (let i = 0; i < root.systemCategoryPrefixes.length; i++) {
            if (lower.indexOf(root.systemCategoryPrefixes[i]) === 0)
                return root.groupSystem;
        }
        for (let i = 0; i < root.simpleCategoryPrefixes.length; i++) {
            if (lower.indexOf(root.simpleCategoryPrefixes[i]) === 0)
                return root.groupSimple;
        }
        return -1;
    }

    // Синхронная часть: нужна и для UI-биндингов, и для истории.
    // Асинхронные слои 2-3 кладут результат в classifications.
    function forcedGroupOf(notification) {
        const hints = notification.hints || ({});
        const value = String(hints["x-velora-group"] || "").toLowerCase();
        if (value === "system")
            return root.groupSystem;
        if (value === "simple")
            return root.groupSimple;
        if (value === "critical")
            return root.groupCritical;
        return -1;
    }

    function groupFor(notification) {
        root.classificationRevision;
        if (notification === null || notification === undefined)
            return root.groupSimple;
        if (notification.urgency === NotificationUrgency.Critical)
            return root.groupCritical;

        // История: сохранённая группа авторитетна
        if (notification.notificationId !== undefined
                && notification.group !== undefined)
            return notification.group;

        // Явная группа из подсказки: уведомления самой оболочки
        const forced = root.forcedGroupOf(notification);
        if (forced >= 0)
            return forced;

        const category = root.categoryOf(notification);
        if (category !== "") {
            const byCategory = root.categoryGroup(category);
            return byCategory >= 0 ? byCategory : root.groupSimple;
        }

        if (notification.notificationId === undefined) {
            const cached = root.classifications[String(notification.id)];
            if (cached !== undefined)
                return cached.group;
        }
        if (notification.group !== undefined)
            return notification.group;
        return root.groupSimple;
    }

    function reasonFor(notification) {
        if (notification === null || notification === undefined)
            return "default:null";
        if (notification.notificationId !== undefined)
            return notification.groupReason || "history";
        const cached = root.classifications[String(notification.id)];
        if (cached !== undefined)
            return cached.reason;
        const forced = root.forcedGroupOf(notification);
        if (forced >= 0)
            return "hint:" + root.groupName(forced);
        const category = root.categoryOf(notification);
        if (category !== "")
            return "category:" + category;
        if (String(notification.desktopEntry || "") !== "")
            return "desktop:pending";
        if (root.senderPidOf(notification) > 0)
            return "pid:pending";
        return "default";
    }

    function senderPidOf(notification) {
        const hints = notification.hints || ({});
        const value = Number(hints["sender-pid"]);
        return Number.isFinite(value) && value > 0 ? value : 0;
    }

    function desktopEntryFor(id) {
        if (id === "")
            return null;
        let entry = DesktopEntries.byId(id);
        if (entry === null && id.endsWith(".desktop"))
            entry = DesktopEntries.byId(id.slice(0, -8));
        if (entry === null && !id.endsWith(".desktop"))
            entry = DesktopEntries.byId(id + ".desktop");
        return entry;
    }

    // Запасной поиск по имени приложения: exe может не совпасть
    // с командой .desktop, хотя запись у приложения есть.
    // heuristicLookup не находит Telegram по имени, поэтому сравниваем сами.
    function desktopEntryForName(name) {
        const value = String(name || "").trim().toLowerCase();
        if (value === "")
            return null;
        const list = root.desktopApplications;
        for (let i = 0; i < list.length; i++) {
            const entry = list[i];
            const entryName = String(entry.name || "").toLowerCase();
            const id = String(entry.id || "").toLowerCase();
            const startup = String(entry.startupClass || "").toLowerCase();
            if (entryName === value || id === value
                    || id === value + ".desktop" || startup === value)
                return entry;
        }
        return null;
    }

    function desktopGroup(entry) {
        if (entry === null || entry === undefined)
            return root.groupSimple;
        if (entry.noDisplay)
            return root.groupSystem;
        const categories = entry.categories || [];
        for (let i = 0; i < categories.length; i++) {
            const name = String(categories[i]).toLowerCase();
            if (name === "system" || name === "hardwaresettings"
                    || name === "settings")
                return root.groupSystem;
        }
        return root.groupSimple;
    }

    function desktopReason(entry, group) {
        if (entry === null || entry === undefined)
            return "desktop:not-found";
        if (entry.noDisplay)
            return "desktop:NoDisplay";
        const categories = entry.categories || [];
        for (let i = 0; i < categories.length; i++) {
            const name = String(categories[i]).toLowerCase();
            if (name === "system" || name === "hardwaresettings"
                    || name === "settings")
                return "desktop:categories:System";
            if (name === "network" || name === "instantmessaging"
                    || name === "email")
                return "desktop:categories:Network";
        }
        return group === root.groupSystem
            ? "desktop:categories:System" : "desktop:categories:Other";
    }

    function setDesktopCache(key, group, reason) {
        const next = Object.assign({}, root.desktopCache);
        next[key] = { group: group, reason: reason };
        root.desktopCache = next;
    }

    function exeHasDesktop(exe) {
        if (exe === "")
            return false;
        if (root.exeCache[exe] !== undefined)
            return root.exeCache[exe];
        const base = exe.split("/").pop();
        const list = root.desktopApplications;
        // Список ещё не загружен: не кэшируем ложный результат.
        // После applicationsChanged классификация пересчитается.
        if (list.length === 0)
            return false;
        let found = false;
        for (let i = 0; i < list.length && !found; i++) {
            const command = list[i].command || [];
            if (command.length === 0)
                continue;
            const first = String(command[0]);
            if (first === exe || first.split("/").pop() === base)
                found = true;
        }
        const next = Object.assign({}, root.exeCache);
        next[exe] = found;
        root.exeCache = next;
        return found;
    }

    function applyClassification(notification, group, reason) {
        if (notification === null || notification === undefined)
            return;
        const key = String(notification.id);
        const next = Object.assign({}, root.classifications);
        next[key] = { group: group, reason: reason };
        root.classifications = next;
        root.classificationRevision += 1;
        root.logClassification(notification, group, reason);
        root.updateRecord(notification);
        root.refreshDeadline(notification);
    }

    function classify(notification) {
        if (notification === null || notification === undefined)
            return;
        if (notification.notificationId !== undefined)
            return;

        // Подсказка группы важнее категории и PID
        const forced = root.forcedGroupOf(notification);
        if (forced >= 0) {
            root.applyClassification(notification, forced,
                "hint:" + root.groupName(forced));
            return;
        }

        const category = root.categoryOf(notification);
        if (category !== "") {
            const byCategory = root.categoryGroup(category);
            root.applyClassification(notification,
                byCategory >= 0 ? byCategory : root.groupSimple,
                "category:" + category);
            return;
        }

        const desktop = String(notification.desktopEntry || "");
        if (desktop !== "") {
            const cached = root.desktopCache[desktop];
            if (cached !== undefined) {
                root.applyClassification(notification, cached.group,
                    cached.reason);
                return;
            }
            const entry = root.desktopEntryFor(desktop);
            const group = root.desktopGroup(entry);
            const reason = root.desktopReason(entry, group);
            root.setDesktopCache(desktop, group, reason);
            root.applyClassification(notification, group, reason);
            return;
        }

        const pid = root.senderPidOf(notification);
        if (pid > 0) {
            const cached = root.pidCache[String(pid)];
            if (cached !== undefined
                    && Date.now() - cached.at < 30000) {
                root.applyClassification(notification, cached.group,
                    cached.reason);
                return;
            }
            root.pidQueue.push({
                id: String(notification.id),
                pid: pid,
                appName: notification.appName,
                category: "",
                desktopEntry: ""
            });
            root.pidQueue = root.pidQueue.slice();
            root.startPidLookup();
            return;
        }

        root.applyClassification(notification, root.groupSimple, "default");
    }

    function liveForId(id) {
        const list = root.live;
        for (let i = 0; i < list.length; i++) {
            if (String(list[i].id) === id)
                return list[i];
        }
        return null;
    }

    function startPidLookup() {
        if (root.activePidTask !== null || root.pidQueue.length === 0)
            return;
        const task = root.pidQueue[0];
        root.pidQueue = root.pidQueue.slice(1);
        root.activePidTask = task;
        pidReader.command = ["readlink", "-f",
            "/proc/" + String(task.pid) + "/exe"];
        pidReader.running = true;
    }

    function finishPidLookup(text) {
        const task = root.activePidTask;
        root.activePidTask = null;
        if (task !== null) {
            const exe = String(text || "").trim();
            let group = root.groupSimple;
            let reason = "pid:unreadable";
            if (exe !== "") {
                if (root.exeHasDesktop(exe)) {
                    group = root.groupSimple;
                    reason = "pid:desktop";
                } else {
                    // exe не совпал с командой .desktop. Пробуем имя
                    // приложения: так ловятся Telegram и подобные.
                    const entry = root.desktopEntryForName(task.appName);
                    if (entry !== null && entry !== undefined) {
                        group = root.desktopGroup(entry);
                        reason = "pid:app-name:" + entry.id
                            + (group === root.groupSystem ? ":system" : "");
                    } else {
                        group = root.groupSystem;
                        reason = "no-desktop";
                    }
                }
            }
            const next = Object.assign({}, root.pidCache);
            next[String(task.pid)] = {
                group: group, reason: reason, at: Date.now()
            };
            root.pidCache = next;
            const notification = root.liveForId(task.id);
            if (notification !== null) {
                root.applyClassification(notification, group, reason);
            } else {
                const cached = Object.assign({}, root.classifications);
                cached[task.id] = { group: group, reason: reason };
                root.classifications = cached;
                root.classificationRevision += 1;
                console.debug("[notifications] class id=" + task.id
                    + " app=" + task.appName
                    + " category=" + task.category
                    + " desktop=" + task.desktopEntry
                    + " pid=" + task.pid
                    + " group=" + root.groupName(group)
                    + " reason=" + reason);
            }
        }
        Qt.callLater(root.startPidLookup);
    }

    function logClassification(notification, group, reason) {
        const hints = notification.hints || ({});
        const pid = root.senderPidOf(notification);
        console.debug("[notifications] class id=" + notification.id
            + " app=" + notification.appName
            + " category=" + root.categoryOf(notification)
            + " desktop=" + String(notification.desktopEntry || "")
            + " pid=" + pid
            + " group=" + root.groupName(group)
            + " reason=" + reason);
    }

    function clearClassificationCaches() {
        root.desktopCache = ({});
        root.exeCache = ({});
        root.pidCache = ({});
    }

    function reclassifyLive() {
        const list = root.live.slice();
        for (let i = 0; i < list.length; i++)
            root.classify(list[i]);
    }

    function displayTimeFor(group) {
        if (group === root.groupCritical)
            return root.criticalDisplayTime;
        if (group === root.groupSystem)
            return root.systemDisplayTime;
        return root.simpleDisplayTime;
    }

    function colorForGroup(group) {
        if (group === root.groupCritical)
            return Theme.color1;
        if (group === root.groupSystem)
            return Theme.color3;
        return Theme.color4;
    }

    function groupName(group) {
        if (group === root.groupCritical)
            return "Критическое";
        if (group === root.groupSystem)
            return "Система";
        return "Приложение";
    }

    // Время жизни строго по группе: 5 с обычные, 3 с системные, 0 critical.
    // expire_timeout приложения намеренно не используется.
    function timeoutFor(notification) {
        const group = root.groupFor(notification);
        if (group === root.groupCritical)
            return 0;
        if (group === root.groupSystem)
            return root.systemDisplayTime;
        return root.simpleDisplayTime;
    }

    function shouldToast(notification) {
        if (notification.urgency === NotificationUrgency.Critical)
            return true;
        return !root.doNotDisturb;
    }

    function setDoNotDisturb(value) {
        state.doNotDisturb = value;
        if (value) {
            root.toasts = [];
            NotificationLauncherState.close();
        }
    }

    function toggleDoNotDisturb() {
        root.setDoNotDisturb(!root.doNotDisturb);
    }

    function toggleSoundMuted() {
        state.soundMuted = !root.soundMuted;
    }

    function pushToast(notification) {
        let list = root.toasts.slice();
        // Обновлённое уведомление поднимается наверх
        list = list.filter(item => item !== notification);
        list.unshift(notification);
        if (list.length > root.maxToasts)
            list = list.slice(0, root.maxToasts);
        root.toasts = list;
    }

    function removeToast(notification) {
        root.toasts = root.toasts.filter(item => item !== notification);
    }

    function setDeadline(notification, timeout) {
        const key = String(notification.id);
        const next = Object.assign({}, root.deadlines);
        if (timeout > 0)
            next[key] = Date.now() + timeout;
        else
            delete next[key];
        root.deadlines = next;
    }

    // Замена уведомления не приходит сигналом notification:
    // Quickshell обновляет тот же объект. Срок жизни пересчитываем
    // по изменению полей, иначе остаётся дедлайн старой версии.
    function refreshDeadline(notification) {
        if (notification === null || notification === undefined)
            return;
        // Срок на паузе под курсором: не воскрешаем его пересчётом группы.
        // Отсчёт задаст hold(false) после ухода курсора.
        if (root.heldKey === String(notification.id))
            return;
        root.setDeadline(notification, root.timeoutFor(notification));
    }

    function clearDeadline(notification) {
        const key = String(notification.id);
        if (root.deadlines[key] === undefined)
            return;
        const next = Object.assign({}, root.deadlines);
        delete next[key];
        root.deadlines = next;
    }

    // Пауза срока жизни показанного уведомления, пока курсор внутри.
    // Срок снимается на входе и начинается заново на выходе:
    // иначе уведомление с малым expireTimeout закрыло бы лаунчер.
    property var heldKey: ""

    function hold(notification, value) {
        if (notification === null || notification === undefined)
            return;
        const key = String(notification.id);
        if (value) {
            root.heldKey = key;
            root.clearDeadline(notification);
            return;
        }
        if (root.heldKey !== key)
            return;
        root.heldKey = "";
        root.setDeadline(notification, root.timeoutFor(notification));
    }

    // Держим список живым, но не бесконечным: старые обычные уведомления
    // истекают первыми, critical не трогаем до отдельного предела.
    // incoming может ещё не попасть в trackedNotifications: учитываем его.
    function trim(incoming) {
        const list = root.live.slice();
        if (incoming !== undefined && incoming !== null
                && list.indexOf(incoming) < 0)
            list.push(incoming);
        const critical = [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].urgency === NotificationUrgency.Critical)
                critical.push(list[i]);
        }
        let removedCritical = 0;
        if (critical.length > root.maxCritical) {
            const over = critical.length - root.maxCritical;
            console.warn("[Notifications] critical cap", root.maxCritical,
                "exceeding", critical.length);
            for (let i = 0; i < over; i++) {
                critical[i].expire();
                removedCritical += 1;
            }
        }
        let excess = list.length - removedCritical - root.maxLive;
        if (excess <= 0)
            return;
        for (let i = 0; i < list.length && excess > 0; i++) {
            const item = list[i];
            if (item.urgency === NotificationUrgency.Critical)
                continue;
            item.expire();
            excess -= 1;
        }
    }

    // Запись в историю: сохраняются все уведомления, не только critical
    function remember(notification) {
        const key = String(notification.id);
        if (root.historyIds[key]) {
            root.updateRecord(notification);
            return;
        }
        const record = {
            uid: Date.now().toString(36) + "-" + key,
            notificationId: notification.id,
            appName: notification.appName,
            appIcon: notification.appIcon,
            desktopEntry: notification.desktopEntry,
            summary: notification.summary,
            body: notification.body,
            group: root.groupFor(notification),
            groupReason: root.reasonFor(notification),
            urgency: notification.urgency,
            category: root.categoryOf(notification),
            senderPid: root.senderPidOf(notification),
            image: notification.image,
            time: Date.now()
        };
        let records = [record].concat(state.records || []);
        if (records.length > root.maxHistory) {
            records = records.slice(0, root.maxHistory);
            // Пересборка: старые ключи не должны накапливаться.
            // id сбрасываются после перезапуска, поэтому при совпадении
            // оставляем первую запись — она самая новая.
            const rebuilt = {};
            for (let i = 0; i < records.length; i++) {
                const item = records[i];
                const itemKey = String(item.notificationId);
                if (rebuilt[itemKey] === undefined)
                    rebuilt[itemKey] = item.uid;
            }
            root.historyIds = rebuilt;
        } else {
            const ids = Object.assign({}, root.historyIds);
            ids[key] = record.uid;
            root.historyIds = ids;
        }
        state.records = records;
    }

    // Категория из hints; у записи истории — сохранённое поле
    function categoryOf(notification) {
        const hints = notification.hints || ({});
        return String(hints["category"] || notification.category || "");
    }

    // Источник значка: image-path важнее appIcon и desktopEntry.
    // Quickshell отдаёт image как image://icon/... или file://...
    function iconSource(entry) {
        if (entry === null || entry === undefined)
            return "";
        const image = String(entry.image || "");
        // image://qsimage — временный провайдер живого уведомления.
        // В записи истории он уже недоступен: берём appIcon.
        const transientImage = entry.notificationId !== undefined
            && image.indexOf("image://qsimage/") === 0;
        if (image !== "" && !transientImage) {
            if (image.indexOf("://") >= 0)
                return image;
            if (image.charAt(0) === "/")
                return "file://" + image;
            return Quickshell.iconPath(image, "dialog-information");
        }
        const appIcon = String(entry.appIcon || "");
        const desktopEntry = String(entry.desktopEntry || "");
        return Quickshell.iconPath(appIcon !== "" ? appIcon : desktopEntry,
            "dialog-information");
    }

    // Замена обновляет ту же запись: id сохраняется, новых строк нет
    function updateRecord(notification) {
        const key = String(notification.id);
        const uid = root.historyIds[key];
        if (!uid)
            return;
        const records = state.records || [];
        let found = false;
        const next = records.map(item => {
            if (item.uid !== uid)
                return item;
            found = true;
            return Object.assign({}, item, {
                appName: notification.appName,
                appIcon: notification.appIcon,
                desktopEntry: notification.desktopEntry,
                summary: notification.summary,
                body: notification.body,
                group: root.groupFor(notification),
                groupReason: root.reasonFor(notification),
                urgency: notification.urgency,
                category: root.categoryOf(notification),
                senderPid: root.senderPidOf(notification),
                image: notification.image
            });
        });
        if (found)
            state.records = next;
    }

    // После перезагрузки оболочки живое уведомление приходит повторно
    // с прошлым id: возвращаем связь с уже сохранённой записью.
    function linkRecord(notification) {
        const key = String(notification.id);
        if (root.historyIds[key])
            return;
        const records = state.records || [];
        for (let i = 0; i < records.length; i++) {
            const item = records[i];
            if (item.notificationId === notification.id
                    && item.summary === notification.summary
                    && item.body === notification.body
                    && item.appName === notification.appName) {
                const ids = Object.assign({}, root.historyIds);
                ids[key] = item.uid;
                root.historyIds = ids;
                return;
            }
        }
        root.remember(notification);
    }

    // Пользователь закрыл уведомление сам: запись удаляется
    function removeRecord(notification) {
        const key = String(notification.id);
        const uid = root.historyIds[key];
        if (!uid)
            return;
        state.records = (state.records || []).filter(item => item.uid !== uid);
        const ids = Object.assign({}, root.historyIds);
        delete ids[key];
        root.historyIds = ids;
    }

    // Запись истории уже показана как живое уведомление.
    // Проверяем реально живые id, а не весь индекс записей.
    function isRecordLive(uid) {
        const list = root.live;
        for (let i = 0; i < list.length; i++) {
            const key = String(list[i].id);
            if (root.historyIds[key] === uid)
                return true;
        }
        return false;
    }

    // Действие по умолчанию: D-Bus-идентификатор "default"
    function defaultActionOf(notification) {
        if (notification === null || notification === undefined)
            return null;
        const list = notification.actions || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].identifier === "default")
                return list[i];
        }
        return null;
    }

    function activate(notification) {
        const action = root.defaultActionOf(notification);
        if (action !== null)
            action.invoke();
        // Resident остаётся живым после действия, но очередь показа
        // больше не должна его держать
        if (action !== null && notification.resident) {
            root.removeToast(notification);
            if (root.toasts.length === 0)
                NotificationLauncherState.close();
        }
    }

    function dismiss(notification) {
        notification.dismiss();
    }

    function dismissAll() {
        const list = root.live.slice();
        for (let i = 0; i < list.length; i++)
            list[i].dismiss();
        root.toasts = [];
        NotificationLauncherState.close();
    }

    function dismissRecord(uid) {
        state.records = (state.records || []).filter(item => item.uid !== uid);
        const ids = Object.assign({}, root.historyIds);
        for (const key in ids) {
            if (ids[key] === uid)
                delete ids[key];
        }
        root.historyIds = ids;
    }

    function clearHistory() {
        state.records = [];
        root.historyIds = ({});
    }

    function clearAll() {
        root.dismissAll();
        root.clearHistory();
    }

    // Звук уведомления: готовый файл freedesktop из системы.
    // Троттлинг: не чаще одного раза в 1000 мс.
    function playSound() {
        if (root.soundMuted)
            return;
        const now = Date.now();
        if (now - root.lastSoundAt < 1000)
            return;
        root.lastSoundAt = now;
        soundProc.startDetached();
    }

    // Приложение просит не звенеть: подсказка suppress-sound
    function isSoundSuppressed(notification) {
        const hints = notification.hints || ({});
        return hints["suppress-sound"] === true;
    }

    Process {
        id: pidReader
        command: []
        stdout: StdioCollector {
            id: pidReaderOut
        }

        onExited: root.finishPidLookup(pidReaderOut.text)
    }

    // Установка/удаление .desktop меняет состояние: кэши недействительны,
    // живые уведомления пересчитываются без перезапуска.
    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.clearClassificationCaches();
            root.reclassifyLive();
        }
    }

    Process {
        id: soundProc
        command: ["paplay", "/usr/share/sounds/freedesktop/stereo/bell.oga"]
    }

    NotificationServer {
        id: server

        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        // Временно включено: браузерам нужна capability "actions".
        // UI для non-default кнопок пока не рисуется; default-клик работает.
        actionsSupported: true
        keepOnReload: true

        onNotification: (notification) => {
            notification.tracked = true;

            // replaces_id: срок жизни пересчитывается на том же объекте
            notification.expireTimeoutChanged.connect(() => {
                root.refreshDeadline(notification);
            });
            notification.urgencyChanged.connect(() => {
                root.refreshDeadline(notification);
                root.updateRecord(notification);
            });
            notification.summaryChanged.connect(() => {
                root.updateRecord(notification);
                root.refreshDeadline(notification);
            });
            notification.bodyChanged.connect(() => {
                root.updateRecord(notification);
                root.refreshDeadline(notification);
            });
            notification.appNameChanged.connect(() => {
                root.updateRecord(notification);
            });
            notification.appIconChanged.connect(() => {
                root.updateRecord(notification);
            });
            notification.desktopEntryChanged.connect(() => {
                root.updateRecord(notification);
                root.classify(notification);
            });
            notification.imageChanged.connect(() => {
                root.updateRecord(notification);
            });
            notification.hintsChanged.connect(() => {
                root.updateRecord(notification);
                root.classify(notification);
            });

            notification.closed.connect((reason) => {
                // Уведомление могло быть на паузе: снимаем связь только
                // с ним, чужое закрытие не должно сбрасывать паузу другого
                if (root.heldKey === String(notification.id))
                    root.heldKey = "";
                root.removeToast(notification);
                root.clearDeadline(notification);
                const key = String(notification.id);
                if (root.classifications[key] !== undefined) {
                    const next = Object.assign({}, root.classifications);
                    delete next[key];
                    root.classifications = next;
                    root.classificationRevision += 1;
                }
                // Закрытие пользователем удаляет запись.
                // Истечение и CloseNotification оставляют запись и её индекс.
                if (reason === NotificationCloseReason.Dismissed)
                    root.removeRecord(notification);
                if (root.toasts.length === 0)
                    NotificationLauncherState.close();
            });

            // Уведомления прошлой загрузки не показываем заново:
            // critical остаётся и связывается с записью,
            // обычные закрываются, чтобы не висели без срока
            if (notification.lastGeneration) {
                root.linkRecord(notification);
                if (notification.urgency !== NotificationUrgency.Critical)
                    notification.expire();
                return;
            }

            // Слои 1-3: category, desktop-entry, sender-pid
            root.classify(notification);

            // История: все уведомления, кроме transient
            if (!notification.transient)
                root.remember(notification);

            if (root.shouldToast(notification)) {
                root.pushToast(notification);
                if (!root.isSoundSuppressed(notification))
                    root.playSound();
                NotificationLauncherState.show();
            }

            root.setDeadline(notification, root.timeoutFor(notification));
            root.trim(notification);
        }
    }

    // Единый таймер на все уведомления: сроки лежат в deadlines
    Timer {
        interval: 100
        repeat: true
        running: Object.keys(root.deadlines).length > 0

        onTriggered: {
            const now = Date.now();
            const list = root.live.slice();
            for (let i = 0; i < list.length; i++) {
                const item = list[i];
                const deadline = root.deadlines[String(item.id)];
                if (deadline !== undefined && now >= deadline)
                    item.expire();
            }
        }
    }

    FileView {
        id: historyFile
        path: Quickshell.statePath("notification-history.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state
            property var records: []
            property bool doNotDisturb: false
            property bool soundMuted: false
        }
    }
}


