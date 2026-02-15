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

- [ ] Addon loads without errors
- [ ] "Currencies" text appears in bottom right of bag
- [ ] Clicking opens popup window above the text
- [ ] Popup shows list of currencies with checkboxes
- [ ] Can select/deselect currencies (max 3)
- [ ] Selected currencies display correctly
- [ ] Icons and amounts are correct
- [ ] Settings persist after /reload

## Known Issues

None yet - awaiting user testing feedback!

## Version

1.0.0 - Initial release
