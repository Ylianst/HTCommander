# AGWPE Protocol

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-agwpe.png?raw=true)

Handi-Talky Commander has support for the AGWPE protocol, which is a popular protocol used in the amateur radio community to connect applications that use packet radio with a radio.

To activate this feature, go the "File" -> "Settings" menu, "Services" tab and "Enable AGWPE Server". You will generally keep the default port of 8000.

Then, you can run your own packet application and connect it to port 8000. You will see a "Port1: Handi-Talky Commander" port available in your application. Sending on this port will send data on the VFO1 of the radio.

You can try the following applications that are available on [this page](https://uz7.ho.ua/packetradio.htm).

 - [chess10.zip](http://uz7.ho.ua/apps/chess10.zip)
 - [checkers6.zip](http://uz7.ho.ua/apps/checkers6.zip)
 - [easyterm49.zip](http://uz7.ho.ua/apps/easyterm49.zip)

### Monitoring received packets

AGWPE clients can independently enable decoded monitor frames (`m`) and raw
monitor frames (`k`). Each command toggles that mode for the sending client.
Decoded UI monitor frames (`U`) include the complete `Via` digipeater path;
digipeaters whose AX.25 H bit is set are marked with `*`.

Raw monitor frames are sent as AGWPE `K` frames. The payload is the complete
received AX.25 frame, including its address path and H bits, without a KISS
wrapper or FCS. Raw monitoring includes received AX.25 frame types beyond UI.
