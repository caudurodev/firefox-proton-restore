-- ---------------------------------------------------------------------------
-- Proton Restore.app — double-click installer for macOS.
--
-- The app carries install.sh and the theme inside its own Resources, runs the
-- installer with --gui so every question is a real dialog, and never opens a
-- Terminal window. All the file work stays in install.sh, which is the same
-- script you can read in the repo.
--
-- Build it with:  ./macos/build-app.sh
-- ---------------------------------------------------------------------------

on run argv
	set selfPath to POSIX path of (path to me)

	-- Inside an .app bundle the theme lives in Contents/Resources; when this
	-- script is run straight from the repo (tests), it sits next to the script.
	if selfPath ends with ".app/" then
		set resDir to selfPath & "Contents/Resources/"
	else
		set resDir to do shell script "/usr/bin/dirname " & quoted form of selfPath
		set resDir to resDir & "/"
	end if

	set installer to resDir & "install.sh"

	try
		do shell script "/bin/test -f " & quoted form of installer
	on error
		display alert "Proton Restore" message "The installer files are missing from this app. Download the release again, or use install.sh from the repository." as critical
		return 1
	end try

	if (count of argv) > 0 then
		-- Called with arguments (tests, or someone passing --dry-run): hand them
		-- to the installer and stay out of the way.
		set extra to ""
		repeat with a in argv
			set extra to extra & " " & quoted form of (a as text)
		end repeat
		set command to "/bin/bash " & quoted form of installer & extra
	else
		set command to "/bin/bash " & quoted form of installer & " --gui"
	end if

	try
		with timeout of 3600 seconds
			do shell script command
		end timeout
	on error errMsg number errNum
		display alert "Proton Restore" message "The installer stopped: " & errMsg as warning
		return 1
	end try

	return 0
end run