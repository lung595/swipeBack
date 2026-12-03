.pragma library
.import "../../ui/Styles.js" as Styles

// The settings page as data: the sections in order and every setting filed under one. The
// view draws this table and the search indexes it; renaming or moving a section is a
// one-line change here. Pure, no state. Tested by tests/settings-sections.test.js.
// The shape is Sands' (lung595/Sands components/settings/Sections.js, same author, MIT).
//
// A setting is { key, section, label, help, words[], default?, anchor? }:
//   key      the key SwipeBack.qml or ui/Stage.qml reads from pluginData, with this default
//   anchor   key of the row to highlight while this one is hidden by the current state
//   words    search synonyms, English and French

// Order is the order of the rail. A section without a setting is hidden.
var SECTIONS = [
    { "id": "gesture", "label": "Gesture" },
    { "id": "apps", "label": "Apps" },
    { "id": "appearance", "label": "Appearance" },
    { "id": "help", "label": "Help" }
];

var SETTINGS = [
    // Gesture: on/off, how far, how quick, how level, which way
    { "key": "active", "section": "gesture", "label": "Swipe to go back", "default": true,
      "help": "Two fingers to the right go back, to the left forward, in any app. One finger from the screen's edge too",
      "words": ["enable", "on", "off", "turn", "activer", "désactiver", "allumer", "geste", "glisser", "retour", "swipe"] },
    { "key": "touchpad", "section": "gesture", "label": "Touchpad", "default": true,
      "help": "Two fingers across the touchpad",
      "words": ["touchpad", "trackpad", "two fingers", "pavé tactile", "deux doigts"] },
    { "key": "touchscreen", "section": "gesture", "label": "Touchscreen", "default": true,
      "help": "One finger from the screen's left or right edge goes back, as on Android",
      "words": ["touchscreen", "touch", "finger", "screen edge", "android", "écran tactile", "doigt", "bord de l'écran"] },
    { "key": "reachMm", "section": "gesture", "label": "Sensitivity", "default": 30,
      "help": "How far the fingers travel before it goes back or forward: shorter is more sensitive",
      "words": ["length", "distance", "reach", "threshold", "far", "mm", "sensibilité", "longueur", "seuil", "loin"] },
    { "key": "flick", "section": "gesture", "label": "Quick flicks", "default": "normal",
      "help": "How little a quick swipe needs: off, normal or strong",
      "words": ["fast", "speed", "quick", "velocity", "short", "rapide", "vitesse", "coup sec", "court", "vif"] },
    { "key": "angle", "section": "gesture", "label": "How level", "default": "normal",
      "help": "How sideways a swipe must start: strict, normal or loose. Loose may fire while you scroll",
      "words": ["angle", "diagonal", "slant", "strict", "loose", "scroll", "accidental", "false", "horizontal", "rigueur", "penché", "souple", "défilement", "involontaire"] },
    { "key": "edgeOnly", "section": "gesture", "label": "From the edge only", "default": false,
      "help": "A swipe acts only when it starts at the touchpad's left or right edge, so a sideways scroll from the middle never does",
      "words": ["edge", "border", "scroll", "horizontal", "sideways", "start", "bord", "défilement", "horizontal", "départ"] },
    { "key": "invert", "section": "gesture", "label": "Swap directions", "default": false,
      "help": "Fingers to the left go back, to the right forward",
      "words": ["invert", "reverse", "natural", "direction", "flip", "inverser", "sens", "naturel", "gauche", "droite"] },
    { "key": "forward", "section": "gesture", "label": "Swipe forward too", "default": true,
      "help": "Off: only back, so a stray swipe never goes forward",
      "words": ["forward", "next", "back only", "avant", "suivant", "retour seul"] },

    // Apps: where it works, then what the swipe does there
    { "key": "appMode", "section": "apps", "label": "Where it works", "default": "all",
      "help": "Every app but the ones left alone, or only the apps you choose",
      "words": ["mode", "allow", "allowlist", "only", "everywhere", "apps", "où", "partout", "seulement", "liste blanche", "applications"] },
    { "key": "excluded", "section": "apps", "label": "Apps left alone", "default": "firefox, librewolf, zen, floorp, waterfox", "anchor": "appMode",
      "help": "Browsers with a swipe of their own would go back twice, so they are left alone",
      "words": ["exclude", "ignore", "skip", "blocklist", "browser", "firefox", "exclure", "ignorer", "navigateur", "exclues"] },
    { "key": "onlyApps", "section": "apps", "label": "Only in these apps", "default": "", "anchor": "appMode",
      "help": "The swipe works in these apps and nowhere else",
      "words": ["include", "allowlist", "whitelist", "chosen", "inclure", "choisies", "seulement"] },
    { "key": "pauseFullscreen", "section": "apps", "label": "Pause in fullscreen", "default": true,
      "help": "Nothing happens while the focused window is fullscreen: a game may use the side buttons",
      "words": ["fullscreen", "game", "video", "pause", "plein écran", "jeu", "vidéo"] },
    { "key": "action", "section": "apps", "label": "Action", "default": "buttons",
      "help": "Mouse side buttons, to what is under the pointer, or Alt+Left and Alt+Right, to the focused window",
      "words": ["button", "mouse", "keyboard", "shortcut", "alt", "arrow", "keys", "side", "bouton", "souris", "clavier", "raccourci", "touches", "flèche"] },

    // Appearance: the bubble and its style, then what every style can be made
    { "key": "indicator", "section": "appearance", "label": "Show the bubble", "default": true,
      "help": "The bubble at the screen's edge while the fingers move. The swipe works without it",
      "words": ["indicator", "bubble", "hide", "visual", "feedback", "indicateur", "bulle", "cacher", "afficher"] },
    { "key": "bubbleStyle", "section": "appearance", "label": "Bubble style", "default": "expressive", "anchor": "indicator",
      "help": "How the bubble moves and fills as you swipe",
      "words": ["style", "animation", "look", "expressive", "theme", "apparence", "animation", "expressif"] },
    { "key": "bubbleSize", "section": "appearance", "label": "Bubble size", "default": "normal", "anchor": "indicator",
      "help": "Small, normal or large",
      "words": ["size", "big", "small", "large", "scale", "taille", "grand", "petit", "grande", "petite"] },
    { "key": "bubbleColor", "section": "appearance", "label": "Bubble colour", "default": "accent", "anchor": "indicator",
      "help": "The theme's accent, neutral greys, or a colour of your own",
      "words": ["color", "colour", "accent", "neutral", "grey", "gray", "tint", "couleur", "neutre", "gris", "teinte"] },
    { "key": "bubbleCustomColor", "section": "appearance", "label": "Custom colour", "default": "", "anchor": "bubbleColor",
      "help": "Your own colour for the bubble, from the shell's colour picker",
      "words": ["custom", "own", "pick", "picker", "hex", "color", "colour", "personnalisée", "couleur", "choisir", "nuancier", "pipette"] },
    { "key": "bubbleStroke", "section": "appearance", "label": "Line thickness", "default": 100, "anchor": "indicator",
      "help": "How thick the bubble's lines are drawn",
      "words": ["stroke", "line", "thick", "thin", "width", "bold", "outline", "épaisseur", "trait", "ligne", "épais", "fin", "contour"] },
    { "key": "bubbleOpacity", "section": "appearance", "label": "Opacity", "default": 100, "anchor": "indicator",
      "help": "How much of what is behind shows through the bubble",
      "words": ["opacity", "transparent", "transparency", "alpha", "see-through", "translucent", "opacité", "transparence", "translucide"] },
    { "key": "bubbleBlur", "section": "appearance", "label": "Blur behind", "default": false, "anchor": "indicator",
      "help": "The compositor blurs what is behind the bubble, like frosted glass",
      "words": ["blur", "frosted", "glass", "background", "backdrop", "flou", "verre", "dépoli", "arrière-plan", "fond"] },
    { "key": "reduceMotion", "section": "appearance", "label": "Reduce motion", "default": false, "anchor": "indicator",
      "help": "No spring, turn or pop: the bubble slides and fills, nothing more",
      "words": ["motion", "animation", "accessibility", "a11y", "calm", "réduire", "mouvement", "accessibilité", "animations", "calme"] },

    // Help: entries with no value of their own, so the section exists and search finds them
    { "key": "report", "section": "help", "label": "Anonymous report",
      "help": "Copy a report of versions, states and the last swipes to paste in a GitHub issue",
      "words": ["bug", "issue", "diagnostic", "debug", "log", "problem", "rapport", "problème", "signaler"] },
    { "key": "resetAll", "section": "help", "label": "Reset everything",
      "help": "Every setting back to its default, each style's own too",
      "words": ["reset", "default", "defaults", "restore", "factory", "clear", "réinitialiser", "défaut", "restaurer", "remettre", "zéro"] }
];

function visibleSettings() {
    return SETTINGS;
}

// What the search looks through: the table, then every style's own knobs (ui/<id>/Knobs.js)
function searchable() {
    return SETTINGS.concat(Styles.knobSettings());
}

// The table's or a knob's entry for a key, undefined when unknown
function entry(key) {
    return searchable().find(x => x.key === key);
}

// The sections that have at least one setting, in table order
function visibleSections() {
    const used = {};
    for (const s of SETTINGS)
        used[s.section] = true;
    return SECTIONS.filter(x => used[x.id]);
}

// The settings of one section, in table order
function settingsOf(sectionId) {
    return SETTINGS.filter(s => s.section === sectionId);
}

// The section id a setting key is filed under, "" when unknown
function sectionOf(key) {
    const s = SETTINGS.find(x => x.key === key);
    return s ? s.section : "";
}

// The default of a key, undefined when it has none (the report row)
function defaultOf(key) {
    const s = SETTINGS.find(x => x.key === key);
    return s ? s.default : undefined;
}
