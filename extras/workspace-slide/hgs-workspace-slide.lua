-- Slide between workspaces (Omarchy turns this off). One movement of the same
-- duration whatever the distance. Speed is in tenths of a second.
hl.curve("hgsSlide", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "hgsSlide", style = "slide" })
