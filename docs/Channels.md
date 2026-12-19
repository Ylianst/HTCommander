# Programming Channels

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-channels.png?raw=true)

In the "Settings" menu you can import and export channels. When exporting, all currently displayed channels are saved in a CSV file with the Chirp format, or the format compatible with the application for this radio.

When importing channel, a new window will show up with the imported channels and you can drag & drop the channels to put them in the position you like.

At any time, you can also drag and drop channels in the radio itself to reposition them as you want. Makes it all very easy to control how you want your channels setup.

## Copying a radio's configuration

1. Connect the source radio and wait for its channels to load. Choose **Help > Radio Backup...** and save the JSON file.
2. Connect and select the target radio. Use the same model and firmware version when cloning radios for a club.
3. Choose **Help > Radio Restore...**, open the JSON file, and confirm the target radio. Keep it connected until the restore finishes, then check its channels and settings.

The backup includes all regions and channel slots, main radio settings, and any APRS/BSS settings, beacon path, and programmable button assignments reported by the radio. It does not copy Bluetooth pairings or HTCommander app settings. Restore replaces channels rather than merging them. Keep a backup of the target radio before restoring: an interrupted restore can leave some channels changed.