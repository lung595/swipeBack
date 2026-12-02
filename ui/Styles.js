.pragma library

// The bubble styles the settings offer, in their order: id (the bubbleStyle setting), the
// name and line of its card, and its file in ui/. Every style takes the inputs listed at the
// top of ui/expressive/SwipeBubble.qml and gives shown, stageWidth and stageHeight (0: the
// whole height of its screen edge).
var STYLES = [
    { "id": "expressive", "label": "Expressive", "file": "expressive/SwipeBubble.qml",
      "help": "A ring fills as you swipe, then turns into a cookie with a little pop" },
    { "id": "sling", "label": "Sling", "file": "sling/SwipeBubble.qml",
      "help": "The edge is an elastic you draw back; let go and it flings the bubble out" },
    { "id": "critter", "label": "Critter", "file": "critter/SwipeBubble.qml",
      "help": "A shy little shape peeks out, bristles, then hops free and rolls home" },
    { "id": "indicator", "label": "Indicator", "file": "indicator/SwipeBubble.qml",
      "help": "Shapes click round as you swipe while a wave fills the screen edge" },
    { "id": "drop", "label": "Drop", "file": "drop/SwipeBubble.qml",
      "help": "A drop of liquid pulled from the edge until its neck snaps" },
    { "id": "comet", "label": "Comet", "file": "comet/SwipeBubble.qml",
      "help": "An orb of light with a trail of sparks, and a burst when it goes" }
];

// The style of an id, the first one when the id is unknown (a style since removed)
function style(id) {
    return STYLES.find(s => s.id === id) ?? STYLES[0];
}
