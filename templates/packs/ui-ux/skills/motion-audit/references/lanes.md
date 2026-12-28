# Lanes of motion-audit

Read versions from the lockfile, and what a setting disables from the emulation run, not from memory.

| Lane | Motion is declared in | Reduced motion is handled by |
|---|---|---|
| CSS, SCSS | `transition`, `animation`, `@keyframes`, `will-change`, View Transitions | `@media (prefers-reduced-motion)`; a global reset covers CSS only |
| Tailwind (`tw-animate-css`, `tailwindcss-animate`) | `transition-*`, `duration-*`, `animate-*`, `animate-in`, `slide-in-from-*` | `motion-reduce:`, `motion-safe:`, or the global reset |
| Motion for React (`motion/react`, formerly Framer Motion) | `animate`, `initial`, `exit`, `whileHover`, `layout`, `transition={{ duration }}`, `useScroll`, `useTransform` | `useReducedMotion()`, `<MotionConfig reducedMotion="user">` |
| GSAP, anime.js, react-spring, Web Animations | `gsap.to/from/fromTo`, `ScrollTrigger`, `el.animate([...])`, `useSpring` | `gsap.matchMedia()`, or a `matchMedia` read |
| Vue, Svelte, Angular | `<Transition>`, Svelte `transition:` and `animate:`, Angular triggers | the global reset where they compile to CSS; a `matchMedia` read where they run on WAAPI or JS |
| Lottie, Rive, video, carousels (Swiper, Embla, Splide, keen-slider, slick) | `loop`, `autoplay`, the `Autoplay()` plugin | a pause control, and autoplay off under reduce |
| Native (grep only) | Reanimated, `Animated`, `AnimationController`, `animate*AsState`, `withAnimation` | the platform's signal, named in the mobile pack's references |
