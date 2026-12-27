# Apps

Anything a person looks at: websites, phone and tablet apps, desktop apps. The platform's own rules are
on the language pages.

## Every screen

- One main thing to do. The words on a button say what happens when it is pressed.
- Follow the platform's habits before inventing something. A Mac app feels like a Mac app.
- Show that something is happening within a tenth of a second. Show progress when it takes longer than
  a second.
- Design the empty, loading, error, offline and too-much-data versions along with the normal one.
- Never lose what a person typed. Prefer undo to "Are you sure?". Ask first only when it can't be undone.
- Errors say what went wrong and what to do, in plain words, next to the problem.
- Support light and dark, large text, and reduced motion.
- Colors, spacing and type come from one set of design tokens per product.

## Accessibility

Meet WCAG 2.2 AA, on every platform.

- Everything works from the keyboard, in a sensible order, with a visible focus.
- Everything has a name a screen reader can say. Use the platform's own controls; they already do.
- Text contrast is at least 4.5 to 1. Color is never the only sign of something.
- Touch targets are at least 44 points on Apple platforms and 48 on Android.
- An automatic check runs in CI. Try each main journey with a screen reader before a big release.

## Web

- Send ready-made HTML where a page can be read without signing in. It works before the scripts load.
- On a mid-range phone, the main content shows within 2.5 seconds, a tap answers within 200
  milliseconds, and nothing jumps.
- Size images for where they appear, in a modern format, with their dimensions set.
- Every page has a title, a description, a canonical address and a share image.
- Set a content security policy, secure cookies and strict transport security.
- Test the current versions of Safari, Chrome, Edge and Firefox, and narrow screens first.

## Phone and desktop

For one product on several operating systems, follow [Cross-platform apps](cross-platform-apps.md).

- Work offline where it makes sense, and sync quietly when the network returns.
- Store the person's data where the platform expects, and let them export it and delete it.
- The version, a way to report a problem and the licenses are easy to find.
- An update never loses settings. Settings from a newer version don't crash an older one.
- Crash reports hold no personal data and are sent only with permission.

## Checking

Compare screenshots of the main screens in light, dark and large text. When a screen changes, the pull
request shows it before and after.
