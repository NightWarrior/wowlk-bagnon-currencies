# Bagnon_Currencies

A companion addon for Bagnon that adds a currency tracker display to your bags.

## Features

- Displays selected currencies next to the gold/silver/copper display
- Click to open a popup selector window
- Select up to 3 currencies to track
- Currency icons and amounts update automatically
- Settings saved per character

## Installation

1. Copy `Bagnon_Currencies` folder to your `Interface\AddOns` directory
2. Ensure Bagnon is installed and enabled
3. Restart WoW or use `/reload`

## Usage

1. Open your bags (B key or backpack icon)
2. Look for "Currencies" text in the bottom right (between broker display and gold)
3. Click on it to open the currency selector
4. Check up to 3 currencies you want to track
5. Selected currencies will appear as [amount][icon] in the bar

## Testing Checklist

- [x] Addon loads without errors
- [x] "Currencies" text appears in bottom right of bag
- [x] Clicking opens popup window above the text
- [x] Popup shows list of currencies with checkboxes
- [x] Can select/deselect currencies (max 3)
- [x] Selected currencies display correctly
- [x] Icons and amounts are correct
- [x] Settings persist after /reload

## Feedback Fixes Completed

- Fixed stale/overlapping currency render after deselecting currencies
- Restored 4th+ stacked selection behavior (row + checkbox interactions)
- Stabilized selector popup anchoring when currency display width changes
- Added subtle per-currency group background/border for cleaner spacing
- Tuned text/icon vertical alignment based on in-game feedback

## Known Issues

No open issues from the latest feedback pass.

## Version

1.0.0 - Initial release
