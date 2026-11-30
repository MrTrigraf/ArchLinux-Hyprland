// Нечёткое совпадение: все символы запроса идут по порядку.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    function match(text, query) {
        if (!query)
            return true;
        if (!text)
            return false;

        const source = text.toLowerCase();
        const target = query.toLowerCase();
        let i = 0;
        for (let j = 0; j < source.length && i < target.length; j++)
            if (source[j] === target[i])
                i += 1;

        return i === target.length;
    }
}
