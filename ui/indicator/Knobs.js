.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "armedGlyph", "label": "Armed arrow", "help": "What the bubble shows once a release would act",
      "words": ["arrow", "icon", "triangle", "ready", "flèche", "icône", "armé"],
      "kind": "choice", "default": "shape",
      "options": [{ "value": "shape", "label": "Shape", "help": "The last shape is a rounded arrowhead" },
                  { "value": "icon", "label": "Icon", "help": "The arrow icon, larger, on a plain disc" }] },
    { "key": "detents", "label": "Shapes", "help": "How many shapes click by on the way to the arrow",
      "words": ["detents", "notches", "clicks", "steps", "crans", "formes", "étapes"],
      "kind": "slider", "min": 2, "max": 8, "step": 1, "default": 5 },
    { "key": "wave", "label": "Edge line", "help": "A line fills the screen's edge from the bubble out",
      "words": ["wave", "progress", "track", "vague", "ligne", "bord", "progression"],
      "kind": "toggle", "default": true },
    { "key": "waveHeight", "label": "Wave height", "help": "How high the edge line waves; 0 is a straight line",
      "words": ["amplitude", "wavy", "straight", "hauteur", "ondulation", "droite"],
      "kind": "slider", "min": 0, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "pulse", "label": "Release pulse", "help": "A release that acts sends a swell out along the edge line",
      "words": ["commit", "ripple", "swell", "impulsion", "onde", "relâcher"],
      "kind": "toggle", "default": true }
];
