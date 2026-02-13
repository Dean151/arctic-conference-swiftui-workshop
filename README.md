# SwiftUI API Workshop

ARCtic Conference 2026 — February 10th 2026 — Thomas Durand

You'll find here a quick recap of what we covered. There are also handful comments within the swift files

## Part 1 — RatingView

- Public API
: Ensure API are accessible from outside the package with tests if that's your case. When building your views, remember who your users are. You? Your team? All your company? The entire developer community? Design the capabilities and the API accordingly.

- Environment Values
: Use custom environment values to forward data to inner views. Allow to move arguments into "modifier" style functions.

- View modifiers
: ViewModifier is only handful if you need to access the Environment, or a State/Binding. Otherwise, it's just boilerplate that we can get rid of.

- Style
: Allow customization of your views using protocols. Inject the protocols using Generics. Only use type erasure if that provides a real value to the API, and measure the cost of doing so.

- Deprecations
: Use the public API tests to also ensure retro-compatibility when updating the code. Deprecate when needed before deleting it, giving a chance to your users to opt-out before it breaks.

## Part 2 — SpeechToTextButton

- Output only
: Arguments and modifier are for input. Binding are for both input and output values. Output only can be built using a closure

- Preference Values
: To build a closure modifier, storing the closure in the environment won't work, as you'll only keep one. An efficient and elegant way to solve this is to keep track of the value using Preference Values instead 

## Take away

Remember who are the users you're building for.

Inspire yourself from how Apple build their own API. Then explore how to reproduce them.

Start by using your views, and see how they feel to improve their exposed API.

What are your required inputs? optional inputs? output only properties? Design accordingly.

An API is safe when it's carefully built. It should be easy to use, feel at home within SwiftUI, and hard to misuse.
It should be easy to do simple things, possible to do complex things; and impossible to do wrong things.
