.pragma library

// Stroke paths of the rail logos, drawn on a 16 x 16 grid at Sands' stroke weight (appearance
// and help are Sands' own, lung595/Sands components/settings/SectionLogos.js, same author, MIT).
// One per section id, so the rail does not depend on an icon font.
var PATHS = {
    "gesture": "M13.5 8h-10M7 4.5L3.5 8L7 11.5",
    "apps": "M2.5 2.5h4.5v4.5h-4.5zM9 2.5h4.5v4.5h-4.5zM2.5 9h4.5v4.5h-4.5zM9 9h4.5v4.5h-4.5z",
    "appearance": "M8 2.5a5.5 5.5 0 1 0 0 11a5.5 5.5 0 0 0 0-11zM3.5 10.5c2-2.6 4-2.6 5.5-.5s2.5 1 3.5 0",
    "help": "M6 6a2 2 0 1 1 3.1 1.7c-.8.5-1.1 1-1.1 1.8M8 12.5h.01M8 1.5a6.5 6.5 0 1 0 0 13a6.5 6.5 0 0 0 0-13z"
};

function pathFor(id) {
    return PATHS[id] || "";
}
