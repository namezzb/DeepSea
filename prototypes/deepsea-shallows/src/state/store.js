import { create } from 'zustand';

export const DEPTH_GARDEN = 86;

export const useExperience = create((set, get) => ({
  phase: 'loading', // loading | prelude | descent | garden
  depth: 0,
  selection: null, // hero | school | plankton
  focusPoint: null,
  cardOpen: false,
  scienceOpen: false,
  qaToast: false,
  soundOn: false,
  hint: null, // dive | explore

  setPhase: (phase) => set({ phase }),
  setDepth: (depth) => set({ depth }),
  beginDescent: () => {
    if (get().phase !== 'prelude') return;
    set({ phase: 'descent', hint: null });
  },
  arriveGarden: () => set({ phase: 'garden', depth: DEPTH_GARDEN, hint: 'explore' }),
  dismissHint: () => set({ hint: null }),
  select: (selection, focusPoint) => {
    if (get().phase !== 'garden') return;
    set({ selection, focusPoint: focusPoint ?? null, cardOpen: false, scienceOpen: false });
    window.setTimeout(() => {
      if (useExperience.getState().selection === selection) set({ cardOpen: true });
    }, 900);
  },
  closeCard: () => set({ selection: null, focusPoint: null, cardOpen: false, scienceOpen: false }),
  toggleScience: () => set((s) => ({ scienceOpen: !s.scienceOpen })),
  showQa: () => {
    set({ qaToast: true });
    window.setTimeout(() => set({ qaToast: false }), 2200);
  },
  toggleSound: () => set((s) => ({ soundOn: !s.soundOn })),
}));
