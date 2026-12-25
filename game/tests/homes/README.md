Homes made by the code of earlier TestFlight builds, one file for each build that changed what a home holds. The name says which.
Each has lived eight days and has a bit of everything its build could make. `_asleep` and `_unnamed` were closed in the first morning.
`faults_builds_test.gd` opens them all in today's game. Nothing in them may be missing or changed, so never edit one: add new files.

To add one, check out the commit the build was made from, run this in it, and copy the file here. Its name is
the build number, with the time as four digits. If the file is the same as the one before, leave it out.

    OUT=/tmp/20261224.0346.json ONLY=keep TEST_CLOCK=1798020000 godot --headless --fixed-fps 160 --path game -s res://tests/keep_home.gd

Builds 20261223.1629 and 20261223.2131 have none, because theirs were the same as 1404's and 1952's. From 20261223.1404 on,
each is `Homes.full` as that build knew it, opened, closed for five hours, opened again and saved by that build. From 20261225.1436 on it is `_lived_in` in `faults_save_test.gd`,
which adds furnished rooms, fields and whatever else a home has come to hold.
