# Simplify Contribution Process

Create a new script that aids in the creation of new scripts for developers

The script should do the following

## Refactor Code
- We should only copy template files once we have obtained user input, to avoid asking user input, user cancelling and then having orphaned files created.
- For consistency we should also ask for the app name using whiptail
- We should continue to sanitize app name like we currently do, but, if the user enters something invalid, instead of exiting like it currently does, we should use whiptail to tell the user the issue such as app name already exists, invalid name etc... then loop back and ask for app name again, this should provide a better user experience
- We should be using the msg_info, msg_error and msg_ok functions everywhere for consistency. In some places we are using echo commands with color values
- We should not show [INFO] Updating ct/appname.sh, we should show [OK] Created ct/appname.sh

## Next
- Need to cross reference another script to compare output
    - Ours uses [OK] [INFO] in color and test in white. I like this, but dont think it follows standards
- We need to consider this script is just for containers, we should name the script according (new-container.sh ?)

## The http reference issue
- I dont want to be referencing YOUR_REPO in the script
- Examine install.func and build.func
- Reference how I done it in my step-ca script
- My thinking is the build.func and install.func should reference local files for development - the template files could be modified for this development branch(ProxmoxVED)

## Update Original Template files
- I think we should streamline the original template files by removing a bunch of the comments for the default values

# DONE
## Update Default Values
- Now we have copied the template files, we need to update the values in our copies (programatically - the script should do this)
- We should now use whiptail to ask for user input (use debian-vm.sh for examples of whiptail usage)
- We should adhere to the coding standards used by the rest of the codebase
- Ask for the author name (default is git username).
- The script should programatically find 'Author: [YourUserName]' and replace [YourUserName] with the author name in the files we copied
- We should also do the same with [SOURCE_URL] - we need to ask user to provide the website url, and replace the [SOURCE_URL] with it.
- Examine the ct/$appname.sh file, and update the default values in the file. For example $APP would be the name we previously entered. For all other values we should ask the user providing a default value. For example var_cpu="[CPU]" would ask the use for the number of CPU Cores and default to 2 as the comment in the files states

## Scaffold new files
- Ask the user for the name of the new app
    - Check this app does not already exist
    - Sanitise the name (must be a valid filename)
- Copy the template files to the correct location with the app filename

## Validate Github Repository
- Check git is installed and we have the username
- Check if there is already a ProxmoxVED folder (or if we are in it)
    - If it is, we need to check it is from the users fork of the script
    - If it is not, we need to  clone the repository (the users fork)
