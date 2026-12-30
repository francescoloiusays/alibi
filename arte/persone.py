"""Chi interroga: forma del viso, espressioni, posa e luci. I nomi dei bersagli sono quelli di MakeHuman."""

ESPR = "expression/units/caucasian/"
BRACCIA = {"upperarm01.L": (0, 56, 0), "upperarm01.R": (0, -56, 0), "clavicle.L": (0, 6, 0), "clavicle.R": (0, -6, 0)}
RABBIA = {ESPR + "eyebrows-*-down": 1.0, ESPR + "nose-compression": 0.8, ESPR + "mouth-depression": 0.7, ESPR + "eye-*-slit": 0.4}

# pelle: (quanto e' chiara, quanto e' segnata)
# luce: (quanto e' davanti, quanto e' in alto, di quanto oscilla), in metri dagli occhi
PERSONE = {
    "ispettore": {
        "pelle": (0.42, 0.6),
        "corpo": {"gender": 1.0, "age": 0.68, "muscle": 0.6, "weight": 0.55, "proportions": 0.6, "height": 0.55},
        "viso": {"nose/nose-hump-incr": 0.7, "nose/nose-scale-depth-incr": 0.4, "chin/chin-width-incr": 0.6, "chin/chin-prominent-incr": 0.5,
                 "head/head-rectangular": 0.6, "cheek/*-cheek-bones-incr": 0.7, "cheek/*-cheek-volume-decr": 0.6, "eyes/*-eye-bag-incr": 0.6,
                 "mouth/mouth-laugh-lines-in": 0.8},
        "calmo": {ESPR + "eyebrows-*-down": 0.45}, "furioso": RABBIA,
        "posa": BRACCIA | {"head": (7, 0, 6)}, "luce": (0.85, 0.42, 0.45),
    },
    "quaglia": {
        "pelle": (0.45, 0.5),
        "corpo": {"gender": 1.0, "age": 0.62, "muscle": 0.35, "weight": 0.88, "proportions": 0.35, "height": 0.45},
        "viso": {"head/head-round": 0.8, "head/head-fat-incr": 0.6, "neck/neck-double-incr": 0.7, "nose/nose-volume-incr": 0.7, "nose/nose-point-up": 0.4,
                 "cheek/*-cheek-volume-incr": 0.6, "eyes/*-eye-bag-incr": 0.5, "eyes/*-eye-corner2-down": 0.6},
        "calmo": {ESPR + "eyebrows-*-inner-up": 0.6},
        "furioso": {ESPR + "eyebrows-*-down": 0.7, ESPR + "eyebrows-*-inner-up": 0.3, ESPR + "mouth-depression": 0.6, ESPR + "nose-compression": 0.4},
        "posa": BRACCIA | {"head": (3, 0, -5)}, "luce": (0.95, 0.27, 0.50),
    },
    "valsecchi": {
        "pelle": (0.50, 0.10),
        "corpo": {"gender": 0.0, "age": 0.60, "muscle": 0.45, "weight": 0.40, "proportions": 0.8, "height": 0.6, "cupsize": 0.45, "firmness": 0.7},
        "viso": {"head/head-oval": 0.6, "cheek/*-cheek-bones-incr": 0.9, "cheek/*-cheek-volume-decr": 0.5, "nose/nose-hump-incr": 0.25,
                 "nose/nose-scale-horiz-decr": 0.4, "chin/chin-triangle": 0.3, "eyes/*-eye-corner2-up": 0.5, "mouth/mouth-upperlip-volume-incr": 0.5,
                 "mouth/mouth-lowerlip-volume-incr": 0.6},
        "calmo": {ESPR + "mouth-corner-puller": 0.35, ESPR + "eyebrows-left-up": 0.35},
        "furioso": {ESPR + "mouth-corner-puller": 0.10, ESPR + "eyebrows-left-up": 0.9, ESPR + "eye-*-slit": 0.45},
        "posa": BRACCIA | {"head": (4, 5, 14)}, "luce": (0.42, 0.55, 0.62),
    },
    "malaspina": {
        "pelle": (0.36, 1.0),
        "corpo": {"gender": 1.0, "age": 0.64, "muscle": 0.85, "weight": 0.68, "proportions": 0.4, "height": 0.6},
        "viso": {"head/head-square": 0.9, "chin/chin-width-incr": 0.8, "chin/chin-jaw-drop-incr": 0.5, "nose/nose-scale-horiz-incr": 0.5, "nose/nose-hump-incr": 0.4,
                 "eyes/*-eye-bag-incr": 0.9, "forehead/forehead-trans-forward": 0.4, "forehead/forehead-nubian-incr": 0.5, "neck/neck-scale-horiz-incr": 0.6,
                 "mouth/mouth-laugh-lines-in": 1.0},
        "calmo": {ESPR + "eyebrows-*-down": 0.7, ESPR + "eye-*-slit": 0.25}, "furioso": RABBIA | {ESPR + "mouth-upward-retraction": 0.5, ESPR + "eye-*-slit": 0.6},
        "posa": BRACCIA | {"head": (12, 0, -4)}, "luce": (0.42, 0.62, 0.45),
    },
    "canarino": {
        "pelle": (0.40, 0.45),
        "corpo": {"gender": 1.0, "age": 0.53, "muscle": 0.25, "weight": 0.22, "proportions": 0.35, "height": 0.3},
        "viso": {"head/head-invertedtriangular": 0.8, "nose/nose-scale-depth-incr": 0.8, "nose/nose-scale-vert-incr": 0.5, "nose/nose-point-down": 0.5, "ears/*-ear-wing-incr": 0.9,
                 "ears/*-ear-scale-incr": 0.5, "chin/chin-prominent-incr": 0.3, "cheek/*-cheek-volume-decr": 0.9, "mouth/mouth-scale-horiz-incr": 0.5},
        "calmo": {ESPR + "mouth-corner-puller": 0.7, ESPR + "eyebrows-right-up": 0.6},
        "furioso": {ESPR + "mouth-corner-puller": 0.0, ESPR + "eyebrows-*-down": 0.5, ESPR + "eye-*-slit": 0.4},
        "posa": BRACCIA | {"head": (2, -8, -12)}, "luce": (0.60, 0.55, 0.50),
    },
    "rovere": {
        "pelle": (0.42, 0.55),
        "corpo": {"gender": 1.0, "age": 0.78, "muscle": 0.4, "weight": 0.45, "proportions": 0.75, "height": 0.7},
        "viso": {"head/head-oval": 0.7, "nose/nose-hump-incr": 0.9, "nose/nose-scale-vert-incr": 0.3, "nose/nose-scale-horiz-decr": 0.5, "cheek/*-cheek-bones-incr": 0.8,
                 "cheek/*-cheek-volume-decr": 0.8, "forehead/forehead-scale-vert-incr": 0.6, "mouth/mouth-scale-vert-decr": 0.4, "chin/chin-cleft-incr": 0.5},
        "calmo": {ESPR + "eyebrows-right-up": 0.5, ESPR + "mouth-corner-puller": 0.15}, "furioso": RABBIA | {ESPR + "mouth-compression": 0.6},
        "posa": BRACCIA | {"head": (-2, 0, 14)}, "luce": (0.40, 0.58, 0.60),
    },
    "giudice": {
        "pelle": (0.46, 0.8),
        "corpo": {"gender": 1.0, "age": 0.92, "muscle": 0.35, "weight": 0.55, "proportions": 0.4, "height": 0.4},
        "viso": {"head/head-age-incr": 0.8, "head/head-oval": 0.4, "nose/nose-volume-incr": 0.5, "nose/nose-point-down": 0.6, "ears/*-ear-scale-incr": 0.7,
                 "eyes/*-eye-bag-incr": 0.9, "neck/neck-double-incr": 0.6, "mouth/mouth-angles-down": 0.4},
        "calmo": {}, "furioso": {ESPR + "eyebrows-*-down": 0.8, ESPR + "mouth-depression": 0.8},
        "posa": BRACCIA | {"head": (8, 0, 0)}, "luce": (0.75, 0.55, 0.45),
    },
}
