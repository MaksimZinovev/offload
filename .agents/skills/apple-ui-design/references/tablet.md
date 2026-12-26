# Tablet

Determine browser or iPadOS first. For a browser apply the web checks too. For iPadOS model the available window, including narrow resizable windows, independently of the physical display. Start with a list of collections, selected items and a detail view. Use NavigationSplitView or equivalent for hierarchies. For a few peer destinations consider adaptive tabs with a sidebar when appropriate.

    Wide       Collections | Inbox | Selected conversation
    Medium     Inbox | Selected conversation, sidebar available
    Compact    Inbox → Selected conversation, back returns to selection

Keep selection, scroll position and unsaved edits through transitions. Preserve a way to reopen hidden columns. Avoid stretching a phone form across the screen. Constrain readable width. Anchor popovers to their trigger, adapt them to compact presentation and return focus on dismissal.

Resize while editing, rotate, attach a keyboard, navigate with shortcuts, switch to touch and try pointer selection. Check drag and drop with a menu alternative. Test Pencil if drawing matters. If multiple windows are supported verify independent navigation and shared data changes. Verify accessible focus after column collapse. See [iPadOS guidance](https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados).
