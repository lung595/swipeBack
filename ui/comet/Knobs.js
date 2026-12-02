.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "glow", "label": "Glow", "help": "How bright the edge and the orb's halo are; none leaves the orb and its sparks",
      "words": ["light", "intensity", "brightness", "haze", "halo", "lueur", "lumière", "intensité", "voile"],
      "kind": "slider", "min": 0, "max": 150, "step": 10, "unit": "%", "default": 100 },
    { "key": "reach", "label": "Light reach", "help": "How far the light spreads from the edge and the orb: low is a thin bright line, high a wide soft glow",
      "words": ["spread", "width", "depth", "edge", "haze", "portée", "étendue", "largeur", "bord"],
      "kind": "slider", "min": 40, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "sparks", "label": "Sparks", "help": "How many sparks the orb sheds as it is drawn out",
      "words": ["particles", "amount", "dust", "étincelles", "particules", "quantité"],
      "kind": "slider", "min": 0, "max": 200, "step": 25, "unit": "%", "default": 100 },
    { "key": "trail", "label": "Trail", "help": "How long the sparks live on their way back to the edge",
      "words": ["tail", "length", "comet", "traîne", "queue", "longueur", "comète"],
      "kind": "slider", "min": 40, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "burst", "label": "Burst", "help": "How big the burst is when the swipe acts: its sparks and its ring",
      "words": ["explosion", "commit", "release", "ring", "éclat", "gerbe", "anneau"],
      "kind": "slider", "min": 0, "max": 200, "step": 25, "unit": "%", "default": 100 }
];
