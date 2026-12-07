# Software Modem

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-softmodem.png?raw=true)

Handi-Talky Commander includes it's own AFSK 1200 baud software modem that you can use in addition to the radio's build in hardware modem. The software modem will transmit error correcting codes (ECC) when sending a packet and will attempt ECC decoding and many more error correction strategies when receiving the packet.

The software modem is enabled in the `Audio -> Software modem" menu and only works when the audio channel is enabled. The softmodem will listen to incoming Bluetooth audio to decode packets. Even if the channel is set to "mute" the softmodem will still work, but you will not hear anything.

## Choosing an AFSK implementation

The **Audio -> Software Modem** and **Audio -> APRS Modem** menus offer:

- **AFSK1200 (Dart)** uses the reference Dart AFSK receiver and transmit tone
  generator. Choose this to compare behavior when investigating a native modem
  crash or compatibility problem.
- **AFSK1200-Fast (Native)** uses the faster native C++ AFSK receiver and transmit
  tone generator on supported platforms.

The choice is saved independently for the general and APRS modems. Existing
AFSK1200 settings retain the fast implementation; internally, `afsk1200` still
means native/fast and `afsk1200Dart` selects Dart. Neither choice changes the
over-the-air format, packet encoding, FX.25 setting, or deduplication. FX.25
Reed-Solomon processing is shared and may still use native code in Dart AFSK
mode. If native packet DSP is unavailable (or disabled with
`HT_PACKET_MODEM_DART=true`), the fast selection also uses Dart.

Both choices are also available for contact modem overrides and Audio Receive
Devices. Paired audio devices continue to follow their radio's modem settings.

On the trasnmit path, the software modem only transmits on VFO A. So, if you use the APRS panel to send data while VFO A is listening to a non-APRS channel, the hardware modem will be used on transmit. ECC codes are always sent when the software modem is used.

On the receive path, both software and hardware modems will work to decode packets at the same time and which ever can decode it first wins. You will not see any duplicate packets. Generally, the hardware modem does it first but if there are errors, the software modem may get a chance to decode it.

In the packet capture panel, you can see what modem was used to send/receive the data and, if the software modem decoded the data, you can see if ECC codes where included in the packet and how many error bits where present.

I don't think there is any drawback to enabling the soft-modem except extra processing being done on the comptuer.
