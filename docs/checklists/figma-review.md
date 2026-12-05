# Figma design review checklist

Run this on every new or changed screen before development.

## States
- [ ] Default, hover, pressed, focused and disabled states for interactive elements
- [ ] Loading, empty, error and success states for each screen
- [ ] Long text, missing images and zero or very large numbers

## Consistency
- [ ] Colours, type, spacing and radius come from the design system
- [ ] Components are design-system components, not detached copies
- [ ] Icons and wording match the rest of the product

## Layout and responsiveness
- [ ] Small phone, large phone, tablet and desktop frames exist where relevant
- [ ] Safe areas, notches and the keyboard are accounted for on mobile
- [ ] Landscape behaviour is defined, or deliberately locked

## Accessibility
- [ ] Text contrast at least 4.5:1 (3:1 for large text and icons)
- [ ] Touch targets at least 44×44 pt (iOS) and 48×48 dp (Android)
- [ ] Information isn't conveyed by colour alone
- [ ] Focus order and screen-reader labels are noted for custom components
- [ ] Layout holds at the largest text size

## Content
- [ ] Final copy, not placeholder text
- [ ] Error messages explain what happened and what to do next
- [ ] Copy works when translated (allow about 30% extra length)

## Handoff
- [ ] Prototype covers the main flow and back navigation
- [ ] Animations and transitions are specified
- [ ] Test ids or accessibility labels are agreed for key elements

**AI prompt (any AI tool with a Figma connection):** "Review this Figma frame against docs/checklists/figma-review.md
and list what's missing. Then draft test cases for the screen."
