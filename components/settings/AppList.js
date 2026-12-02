.pragma library

// The app lists of the Apps section ("Apps left alone", "Only in these apps"): app ids, or
// parts of one, between commas or spaces, as core/Swipe.js skips() reads them. Pure, tested
// by tests/settings-sections.test.js.

function entries(list) {
    return String(list ?? "").split(/[\s,]+/).filter(p => p !== "");
}

// The list with `id` added at its end, or as it was when an entry already covers it
function add(list, id) {
    const have = entries(list);
    const low = String(id ?? "").toLowerCase();
    if (low === "" || have.some(p => low.includes(p.toLowerCase())))
        return list;
    return have.concat([id]).join(", ");
}

// The open windows' app ids the list does not cover yet, once each, sorted
function offers(appIds, list) {
    const have = entries(list).map(p => p.toLowerCase());
    const seen = {};
    return appIds.filter(id => {
        const low = String(id ?? "").toLowerCase();
        if (low === "" || seen[low] || have.some(p => low.includes(p)))
            return false;
        seen[low] = true;
        return true;
    }).sort();
}
