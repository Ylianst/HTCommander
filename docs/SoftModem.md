# Software Modem

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-softmodem.png?raw=true)

Handi-Talky Commander includes it's own AFSK 1200 baud software modem that you can use in addition to the radio's build in hardware modem. The software modem will transmit error correcting codes (ECC) when sending a packet and will attempt ECC decoding and many more error correction strategies when receiving the packet.

The software modem is enabled in the `Audio -> Software modem" menu and only works when the audio channel is enabled. The softmodem will listen to incoming Bluetooth audio to decode packets. Even if the channel is set to "mute" the softmodem will still work, but you will not hear anything.

## Enabling AFSK 1200

The **Audio -> Software Modem** and **Audio -> APRS Modem** menus each offer
**AFSK 1200**, which uses native C++ receive and transmit DSP on Windows, Linux,
macOS, and Android. The two settings are saved independently. A saved
`afsk1200Dart` setting is automatically treated as `afsk1200`. This does not
change the over-the-air format, packet encoding, FX.25 setting, or deduplication.

Contact overrides and Audio Receive Devices use the same **AFSK 1200** option.
Paired audio devices continue to follow their radio's modem settings. On
platforms without native packet DSP, the same option uses the compatibility
implementation where software audio decoding is available.

On the trasnmit path, the software modem only transmits on VFO A. So, if you use the APRS panel to send data while VFO A is listening to a non-APRS channel, the hardware modem will be used on transmit. ECC codes are always sent when the software modem is used.

On the receive path, both software and hardware modems will work to decode packets at the same time and which ever can decode it first wins. You will not see any duplicate packets. Generally, the hardware modem does it first but if there are errors, the software modem may get a chance to decode it.

In the packet capture panel, you can see what modem was used to send/receive the data and, if the software modem decoded the data, you can see if ECC codes where included in the packet and how many error bits where present.

I don't think there is any drawback to enabling the soft-modem except extra processing being done on the comptuer.
