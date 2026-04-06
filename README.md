# btech-bluetooth-mac

macOS Bluetooth audio bridge for BTECH GMRS-PRO radios.

Connects to the GMRS-PRO's HFP Voice Gateway over Bluetooth, providing:
- Bidirectional audio (RX speaker + TX mic) as a virtual audio device
- PTT control via the BS AOC protocol
- Integration with AI responders (Codex, Gemini, etc.)

## GMRS-PRO Bluetooth Services

Discovered via SDP query:

| Service | RFCOMM Ch | UUID | Description |
|---------|-----------|------|-------------|
| Voice Gateway | 1 | `0x111F` (HFP AG) | HFP audio gateway — bidirectional voice |
| BS AOC | 2 | Custom | BS-50 accessory control (PTT, status) |
| SPP Dev | 1 | `0x1101` (SPP) | Serial port profile |

## Architecture

The GMRS-PRO acts as an HFP Audio Gateway (the "phone" side). This tool acts as the HFP Hands-Free unit (the "headset" side), receiving and sending audio over a Bluetooth SCO connection.

## Requirements

- macOS 14+
- BTECH GMRS-PRO with Bluetooth enabled
- Xcode Command Line Tools (for Swift compilation)

## Status

Work in progress.
