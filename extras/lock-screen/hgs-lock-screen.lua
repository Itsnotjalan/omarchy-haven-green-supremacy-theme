-- Let the screensaver play over the lock screen.
-- 1 = shown only: keys and mouse still go to the lock underneath.
hl.layer_rule({ match = { namespace = "^org\\.omarchy\\.screensaver$" }, above_lock = 1 })
