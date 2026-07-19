<<<<<<< HEAD
Tunnel
=======
# Tunnel
>>>>>>> 8b79a8e (Initial commit)

Tunnel is a native macOS focus app that temporarily blocks distracting apps and websites. Choose what you want to block, set a timer, and start a locked focus session from the main window or the menu bar.

## Features

- Block selected macOS apps for a fixed amount of time
- Block websites through the macOS hosts file
- Choose sessions from 15 minutes to 4 hours
- Resume an active session after relaunching or restarting your Mac
- Use Tunnel from a regular window or the menu bar
- Switch between light and dark mode
- Prevent Tunnel from quitting while a session is locked

## Requirements

- macOS 26.5 or later
- An administrator account when blocking websites

## Install Tunnel

1. Download `Tunnel.dmg`.
2. Open the downloaded file.
3. Drag `Tunnel.app` into the **Applications** folder.
4. Open Tunnel from Applications.

If macOS blocks the app because it cannot verify the developer, right-click Tunnel, choose **Open**, and confirm. You may also need to allow it under **System Settings > Privacy & Security**.

## How to use it

1. Enter one or more website addresses, separated by spaces, commas, semicolons, or new lines.
2. Open **Select apps** and choose any installed apps you want to block.
3. Select a focus-session duration.
4. Click **Start**.

Tunnel immediately closes selected apps and closes them again if they are reopened during the session. Websites are redirected locally until the timer ends.

Once a session starts, it cannot be stopped early and Tunnel will refuse to quit until the timer expires. Choose your duration carefully.

## Website-blocking permission

Website blocking requires Tunnel to update `/etc/hosts`, so macOS will request an administrator password when the block is added or removed. App-only sessions do not need this permission.

Tunnel adds entries between these markers and removes them when the session ends:

```text
# TUNNEL BLOCK START
# TUNNEL BLOCK END
```

If a session is interrupted and websites remain blocked, relaunch Tunnel and allow the administrator prompt so it can clean up those entries.

## Privacy

Tunnel works locally on your Mac. The current app does not send the selected apps, website list, or session information to a remote service. Active-session details are stored locally in `UserDefaults` so a session can resume after relaunching.

## Known limitations

- Website blocking applies system-wide and affects every browser.
- Websites using alternate domains may require each domain to be entered separately.
- Tunnel discovers apps in `/Applications`, `/System/Applications`, and the current user's `Applications` folder.
- A user with administrator access can manually reverse hosts-file changes or otherwise bypass local blocking.
<<<<<<< HEAD
=======

## License

No license has been specified yet. All rights are reserved unless a license file is added to the repository.
>>>>>>> 8b79a8e (Initial commit)
