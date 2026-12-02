.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "eyes", "label": "Eyes", "help": "Two small dots over the arrow: they blink and look the way it goes",
      "words": ["face", "dots", "blink", "yeux", "visage", "regard"],
      "kind": "toggle", "default": false },
    { "key": "shyness", "label": "Shyness", "help": "How much it holds back and shivers before it gives way",
      "words": ["shy", "timid", "hesitate", "bristle", "timide", "hésite", "frisson"],
      "kind": "slider", "min": 0, "max": 100, "step": 10, "unit": "%", "default": 50 },
    { "key": "bounce", "label": "Bounce", "help": "How high it hops free, and how springy it follows the fingers",
      "words": ["hop", "jump", "spring", "saut", "rebond", "ressort"],
      "kind": "slider", "min": 0, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "roll", "label": "Roll home", "help": "The turns it rolls on its way home once the swipe acts; none and it slides",
      "words": ["turn", "spin", "rotate", "roule", "tour", "pirouette"],
      "kind": "slider", "min": 0, "max": 3, "step": 1, "default": 1 },
    { "key": "headShake", "label": "Head shake", "help": "It shakes its head before backing away when a swipe is let go short",
      "words": ["no", "cancel", "wobble", "refus", "non", "secoue", "tête"],
      "kind": "toggle", "default": true }
];
