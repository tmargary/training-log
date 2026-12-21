# Training Log interaction design

The workout logger is the most frequently used surface. Keep set entry, timer ticks, tab changes, and search results immediate. Use a visible press state for the controls and reserve scale feedback for occasional actions. Exercise totals and charts should stay readable while they update.

Use motion to explain where an interface comes from or where it went. Bottom sheets move along the vertical axis. A small popover can use its trigger as its origin. Use short ease-out transitions on entry. Avoid staggering functional lists the user needs to scan or select from.

Keep the user's hand in control. A sheet follows the grab handle, the backdrop follows the sheet, and release either dismisses or returns to rest. Leave the scrollable body to native scrolling. Keep Close and Escape available and return keyboard focus to the opener. Respect Reduce Motion without removing access to the action.

Check frequent flows with fast taps, a canceled or reversed drag, and keyboard navigation. Test touch sizes, safe-area spacing, the software keyboard, and long labels in Armenian and English. A desktop browser check cannot establish behavior in iPhone Safari or an installed web app.

Adapted from [Emil Kowalski’s design engineering guidance](https://github.com/emilkowalski/skills).

Use one compact section navigator across the app. Give long labels room to wrap at narrow widths. Keep the identifying column visible when a data table scrolls sideways, and give keyboard users a way to scroll it too.

Exercise details open immediately. Switching chart metrics preserves the expanded workout rows and keyboard position. The profile editor scrolls its questions independently of the save controls. Step changes focus the heading without opening the keyboard.

Make browsing rows tappable across their full width. In workout history, group sessions by month and let search cover the full record, including sessions beyond the first page. Match exercises by completed sets so an exercise that was skipped does not appear to have been trained. Keep occasional export actions beside the library filters.

Treat startup as its own state. Keep the tab bar and header in place while the profile is loading, and show setup only after the account’s profile is known. A completed cache can be used once its account is verified. A failed request must offer a retry and must not open the questionnaire.
