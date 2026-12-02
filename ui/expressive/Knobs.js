.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "shape", "label": "Armed shape", "help": "What the circle turns into once a release would act",
      "words": ["cookie", "flower", "morph", "forme", "fleur", "biscuit"],
      "kind": "choice", "default": "cookie9",
      "options": [{ "value": "cookie9", "label": "Cookie", "help": "Nine scallops" },
                  { "value": "flower", "label": "Flower", "help": "Deep petals" },
                  { "value": "clover4", "label": "Clover", "help": "Four leaves" },
                  { "value": "sunny", "label": "Sun", "help": "Short rays" },
                  { "value": "circle", "label": "Circle", "help": "It stays round" }] },
    { "key": "pop", "label": "Pop", "help": "How much it swells as it takes its shape",
      "words": ["bounce", "scale", "grow", "rebond", "gonfle", "grossit"],
      "kind": "slider", "min": 0, "max": 300, "step": 25, "unit": "%", "default": 100 },
    { "key": "turn", "label": "Turn", "help": "How far it turns on its way in, and half as much again as it pops",
      "words": ["rotate", "rotation", "spin", "tourne", "pivote"],
      "kind": "slider", "min": 0, "max": 180, "step": 10, "unit": "°", "default": 40 },
    { "key": "ring", "label": "Ring", "help": "A ring around the arrow fills with the way gone",
      "words": ["gauge", "progress", "anneau", "jauge", "progression"],
      "kind": "toggle", "default": true }
];
