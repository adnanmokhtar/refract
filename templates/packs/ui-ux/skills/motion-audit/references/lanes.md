# Lanes of motion-audit

Open only the heading of your library. Read versions from the lockfile, and what a setting disables from the emulation run, not from memory.

## CSS / SCSS

- Motion is declared in: `transition`, `animation`, `@keyframes`, `will-change`, View Transitions
- Reduced motion is handled by: `@media (prefers-reduced-motion: reduce)` — a global reset covers CSS only

## Tailwind (+ `tw-animate-css` / `tailwindcss-animate`)

- Motion is declared in: `transition-*`, `duration-*`, `ease-*`, `animate-*`, `animate-in` / `slide-in-from-*`
- Reduced motion is handled by: `motion-reduce:` / `motion-safe:` variants, or the global reset

## Motion for React (`motion/react`; formerly Framer Motion)

- Motion is declared in: `animate`, `initial`, `exit`, `whileHover`, `layout`, `transition={{ duration }}`, `useScroll` / `useTransform`
- Reduced motion is handled by: `useReducedMotion()`, `<MotionConfig reducedMotion="user">` — verify what it disables with the emulation oracle, never from memory

## GSAP, anime.js, react-spring, Web Animations

- Motion is declared in: `gsap.to/from/fromTo`, `ScrollTrigger`, `el.animate([...])`, `useSpring`
- Reduced motion is handled by: `gsap.matchMedia()`, a `matchMedia('(prefers-reduced-motion: reduce)')` read

## Vue / Svelte / Angular

- Motion is declared in: `<Transition>`, Svelte `transition:` / `animate:`, Angular animation triggers
- Reduced motion is handled by: the global reset (these compile to CSS or WAAPI); a `matchMedia` read

## Lottie, Rive, video, carousels (Swiper, Embla, Splide, keen-slider, slick)

- Motion is declared in: `loop`, `autoplay`, `Autoplay()` plugin, `<video autoplay>`
- Reduced motion is handled by: a pause control; autoplay off under reduce

## Native (grep-only)

- Motion is declared in: Reanimated / `Animated`, Flutter `AnimationController`, Compose `animate*AsState`, SwiftUI `withAnimation`
- Reduced motion is handled by: the platform's reduce-motion signal named in the mobile pack's references
