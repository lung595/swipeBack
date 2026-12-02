.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "length", "label": "Elastic length", "help": "How far the elastic runs along the screen edge",
      "words": ["size", "height", "tall", "short", "longueur", "hauteur", "élastique"],
      "kind": "slider", "min": 30, "max": 130, "step": 10, "unit": "%", "default": 100 },
    { "key": "membrane", "label": "Membrane", "help": "A tinted skin fills the space between the elastic and the edge",
      "words": ["fill", "skin", "web", "tint", "membrane", "voile", "remplissage"],
      "kind": "toggle", "default": true },
    { "key": "tension", "label": "Tension", "help": "How hard the elastic pulls: it gives less, grips tighter and springs back faster",
      "words": ["stiff", "tight", "loose", "pull", "resist", "raideur", "tendu", "force"],
      "kind": "slider", "min": 50, "max": 150, "step": 10, "unit": "%", "default": 100 },
    { "key": "speed", "label": "Fling speed", "help": "How fast the bubble is slung out when you let go",
      "words": ["fast", "slow", "throw", "launch", "vitesse", "lancer", "rapide", "lent"],
      "kind": "slider", "min": 50, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "twang", "label": "Twang", "help": "How much the elastic swings on after the fling, 0 for none",
      "words": ["vibrate", "wobble", "bounce", "hum", "vibration", "rebond", "oscillation"],
      "kind": "slider", "min": 0, "max": 200, "step": 10, "unit": "%", "default": 100 }
];
