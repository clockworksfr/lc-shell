pragma Singleton

import QtQuick
import Quickshell
import qs.i18n
import qs.launcher

// Settings search (settings window, launcher): label, keywords in every
// language ("<key>.keywords"), hint and page name; one typo a word is
// forgiven when nothing matches as typed.
Singleton {
    id: root

    // Labels in the current language, folded once.
    readonly property var fields: Index.entries.map(e => ({
                entry: e,
                title: Search.normalize(I18n.tr(e.key)),
                words: Search.normalize(`${I18n.all(e.key)} ${I18n.all(e.key + ".keywords")}`),
                hint: e.hint ? Search.normalize(I18n.tr(e.hint)) : "",
                page: Search.normalize(I18n.tr(`settings.page.${e.page}`))
            }))

    // At most one letter added, missing, changed or two swapped.
    function near(a: string, b: string): bool {
        if (Math.abs(a.length - b.length) > 1)
            return false;
        let i = 0;
        while (i < a.length && a[i] === b[i])
            i++;
        const restA = a.slice(i), restB = b.slice(i);
        return restA.slice(1) === restB || restA === restB.slice(1) || restA.slice(1) === restB.slice(1) || (restA.slice(2) === restB.slice(2) && restA[0] === restB[1] && restA[1] === restB[0]);
    }

    // [{ page, key, hint, score }], best first.
    function results(text: string, max: int): var {
        const query = Search.normalize(text.trim());
        if (!query)
            return [];
        let found = fields.map(f => Object.assign({ score: Search.match(query, [[f.title, 1], [f.words, 0.8], [f.hint, 0.5], [f.page, 0.4]]) }, f.entry)).filter(e => e.score > 0);
        if (!found.length) {
            const typed = query.split(/\s+/).filter(w => w.length >= 4);
            if (typed.length)
                found = fields.filter(f => {
                    const words = `${f.title} ${f.words}`.split(/[^a-z0-9]+/);
                    // The start of a longer word counts too.
                    return typed.every(t => words.some(w => near(t, w) || (w.length > t.length && near(t, w.slice(0, t.length)))));
                }).map(f => Object.assign({ score: 20 }, f.entry));
        }
        return found.sort((a, b) => b.score - a.score).slice(0, max);
    }
}
