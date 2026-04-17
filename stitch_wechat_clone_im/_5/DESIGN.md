# Design System Specification: Editorial Precision

## 1. Overview & Creative North Star: "The Architectural Whisper"
This design system moves away from the "standard utility" feel of traditional instant messaging apps and toward an editorial, high-end experience. We are not just building a chat tool; we are building a digital sanctuary for professional and personal discourse.

**The Creative North Star: Architectural Whisper**
The system is defined by "The Architectural Whisper"—a philosophy where the interface recedes to let the conversation breathe. We achieve this through a "No-Line" architecture, intentional asymmetry in chat bubbles, and a sophisticated hierarchy of surfaces that mimics the tactile quality of layered premium stationery. It feels familiar through its green roots, but premium through its spatial discipline.

---

## 2. Color & Tonal Surface Theory
We are evolving the classic "WeChat Green" into a dynamic palette that utilizes Material 3-inspired tonal layering.

### The Palette
- **Primary (`#006d33`):** The authoritative anchor. Used for high-level actions.
- **Primary Container (`#07C160`):** The signature vibrant green. Used for the "active" state of messages and primary CTAs to maintain familiarity.
- **Surface Hierarchy:** 
    - `surface`: `#f9f9f9` (Main background)
    - `surface-container-low`: `#f3f3f3` (Secondary navigation/search areas)
    - `surface-container-highest`: `#e2e2e2` (Inactive chat bubbles/pressed states)

### The "No-Line" Rule
**Explicit Instruction:** Designers are prohibited from using 1px solid borders (`#EDEDED`) to section content. Boundaries must be defined solely through background color shifts. To separate a chat list from the navigation bar, transition from `surface-container-lowest` to `surface`.

### Signature Textures & Glassmorphism
To add "soul," use a subtle linear gradient on primary buttons: `primary` (#006d33) to `primary_container` (#07c160) at a 135-degree angle. For top navigation bars, utilize **Glassmorphism**: use `surface` at 85% opacity with a `20px` backdrop-blur to allow the content to bleed through softly as it scrolls.

---

## 3. Typography: Editorial Hierarchy
We use a dual-font approach to balance professional authority with conversational warmth.

*   **Headlines & Display:** `Plus Jakarta Sans`. This typeface provides a modern, geometric clarity that feels bespoke. Use `display-sm` for empty state headers and `headline-sm` for profile names in settings.
*   **Body & Labels:** `Inter`. Optimized for high-speed legibility. Use `body-lg` for chat messages to ensure maximum readability and `label-sm` for timestamps.

**Hierarchy as Identity:** 
- User names in chat lists: `title-md` (Inter, Medium weight).
- Snippet of last message: `body-md` (Inter, Regular, `on_surface_variant`).
- System-level alerts: `label-md` (Inter, Bold, Uppercase, Tracking +5%).

---

## 4. Elevation & Depth: The Layering Principle
Forget traditional drop shadows. We communicate hierarchy through **Tonal Layering**.

*   **The Stacking Rule:** Place a `surface-container-lowest` (#ffffff) card on a `surface-container-low` (#f3f3f3) background. This creates a "natural lift" that feels architectural rather than digital.
*   **Ambient Shadows:** For floating action buttons (FAB) or modal sheets, use "Ambient Shadows." 
    - *Values:* `0px 12px 32px rgba(26, 28, 28, 0.06)`. 
    - The shadow is tinted with the `on_surface` color to mimic natural light.
*   **The Ghost Border:** If a container (like a search bar) requires definition on a white background, use the `outline_variant` token at **15% opacity**. Never use a 100% opaque border.

---

## 5. Components

### Chat Bubbles (Asymmetric Sophistication)
- **Incoming:** `surface-container-highest` (#e2e2e2). Corner radius: `xl` (12px), except for the bottom-left corner which should be `sm` (2px).
- **Outgoing:** `primary_container` (#07C160). Text color: `on_primary_container`. Corner radius: `xl` (12px), except for the bottom-right which is `sm` (2px).
- **Constraint:** No borders. No shadows. Use vertical margins to group messages from the same user.

### Lists & Navigation
- **The List Item:** Height: 72px. No dividers. Use a 16px horizontal inset for content. Separation is achieved by the sheer "breathing room" (white space) between items.
- **Search Bar:** Use `surface-container-low` with a `full` (999px) corner radius. The icon should be `outline` color.

### Buttons & Inputs
- **Primary Action:** `primary` gradient, `full` corner radius. Use `title-sm` for the label.
- **Input Field:** `surface-container-low` background, no border. On focus, transition the background to `surface-container-lowest` with a "Ghost Border" of `primary` at 20% opacity.

### Additional Signature Component: "The Contextual Whisper"
A small, non-intrusive chip that appears at the top of the chat thread (`surface-container-highest` background, `label-sm` text) to indicate "Encrypted" or "Reading Mode," providing user confidence without visual clutter.

---

## 6. Do’s and Don’ts

### Do:
- **Do** use `surface-container-lowest` (#ffffff) to highlight the most important interactive elements.
- **Do** lean into `surface-container-low` (#f3f3f3) for the background of the entire app to reduce eye strain compared to pure white.
- **Do** use asymmetrical margins. A wider left margin in the profile section creates an editorial, high-end feel.

### Don’t:
- **Don’t** use 1px dividers between chat list items. Use 24px of vertical space instead.
- **Don’t** use pure black (#000000) for text. Always use `on_surface` (#1a1c1c) to maintain a soft, premium tone.
- **Don’t** use standard "Spring" animations. Use "Standard Deceleration" (Cubic Bezier: 0.2, 0, 0, 1) for a more weighted, professional feel.

---

## 7. Roundedness Scale
To maintain the "Clean & Professional" theme, we use a curated scale:
- `sm` (2px): For "tail" accents on chat bubbles.
- `md` (6px): For small utility components (Checkboxes).
- `xl` (12px): The standard for cards and chat bubbles.
- `full` (999px): For search bars and action buttons.