-- Focus changes ease between opacity levels while the border changes color.
hl.curve("royalGlide", { type = "bezier", points = { {0.22, 0.08}, {0.24, 1.0} } })
hl.animation({ leaf = "global", enabled = true, speed = 2.2, bezier = "royalGlide" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 2.4, bezier = "royalGlide" })
hl.animation({ leaf = "border", enabled = true, speed = 2.4, bezier = "royalGlide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "royalGlide", style = "popin 95%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "royalGlide", style = "popin 98%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "royalGlide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2, bezier = "royalGlide", style = "slidefade 16%" })
