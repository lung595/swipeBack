.pragma library

// This style's own knobs, 3 to 5: the settings page draws a row for each and SwipeBubble.qml
// reads its value as tweaks.<key>. The shape of one is told in ui/Styles.js.
var KNOBS = [
    { "key": "viscosity", "label": "Viscosity", "help": "Thin, it follows the fingers at once and wobbles; thick, it comes late and heavy",
      "words": ["thick", "thin", "lag", "water", "honey", "viscosité", "épais", "fluide", "retard", "miel"],
      "kind": "slider", "min": 0, "max": 100, "step": 10, "unit": "%", "default": 50 },
    { "key": "neck", "label": "Neck", "help": "How thick the neck that holds the drop to the edge is before it breaks",
      "words": ["thread", "bridge", "stretch", "col", "fil", "pont", "étirement"],
      "kind": "slider", "min": 40, "max": 200, "step": 10, "unit": "%", "default": 100 },
    { "key": "ripple", "label": "Ripple", "help": "How high the wave runs out along the edge when the swipe acts; 0: none",
      "words": ["wave", "splash", "onde", "vague", "ondulation"],
      "kind": "slider", "min": 0, "max": 200, "step": 20, "unit": "%", "default": 100 },
    { "key": "gloss", "label": "Gloss", "help": "How bright the glint on the drop is; 0: matt",
      "words": ["shine", "highlight", "glint", "reflet", "brillance", "éclat"],
      "kind": "slider", "min": 0, "max": 200, "step": 20, "unit": "%", "default": 100 },
    { "key": "relief", "label": "Relief", "help": "Light, shade and a soft shadow give the liquid body, so it stands out on pale or bright content; 0: flat",
      "words": ["depth", "shadow", "volume", "contrast", "haze", "ombre", "contraste", "profondeur"],
      "kind": "slider", "min": 0, "max": 100, "step": 10, "unit": "%", "default": 50 }
];
