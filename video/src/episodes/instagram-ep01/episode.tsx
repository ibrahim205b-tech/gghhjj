import React from 'react';
import type {EpisodeConfig, Section} from '../../engine/types';
import {phoneGeom, PhoneState} from '../../engine/stage';
import {E} from '../../theme/easings';
import {cameraPan, cameraReset, cameraZoom} from '../../primitives/Camera';
import {IG_GRADIENT, InstagramIcon} from '../../brands/instagram/InstagramIcon';
import {EXPLORE, ExploreScreen, FEED, FeedScreen, PostDetailScreen, PROFILE, ProfileScreen, REELS, ReelsScreen, SplashScreen, STORY, StoryScreen} from '../../brands/instagram/screens';
import {makeFinale, makeHook} from '../../brands/instagram/scenes';
import {IcComment, IcHeart, IcSend} from '../../brands/instagram/icons';
import captions from '../../../public/episodes/instagram-ep01/captions.json';

/*
 * EPISODE 01 — Instagram (conceptual redesign showcase)
 * ------------------------------------------------------
 * All timings are absolute frames at 30 fps, grouped per scene in `T`.
 * To retime for a real voiceover, adjust the scene anchors in `T` — every key in that
 * scene is expressed relative to its anchor.
 */

const FPS = 30;
const PHONE_W = 560;
const g = phoneGeom(PHONE_W);
const BASE: PhoneState = {cx: 540, cy: 360 + g.height / 2, s: 1, rx: 0, ry: 0};

// Scene anchors (absolute frames).
const T = {
  hook: 0,
  phone: 128, // phone rises, splash screen
  feed: 188,
  stories: 446,
  story2: 566,
  reels: 640,
  explore: 872,
  detail: 986,
  profile: 1056,
  finale: 1262,
  end: 1640,
};

const sections: Section[] = [
  {from: T.feed + 18, to: T.stories - 6, eyebrow: '01 — HOME FEED', title: [{t: 'الرئيسية', hl: 'accent'}]},
  {from: T.stories + 8, to: T.reels - 2, eyebrow: '02 — STORIES', title: [{t: 'القصص', hl: 'accent'}]},
  {from: T.reels + 20, to: T.explore - 4, eyebrow: '03 — REELS', title: [{t: 'ريلز', hl: 'accent'}]},
  {from: T.explore + 12, to: T.profile - 4, eyebrow: '04 — EXPLORE', title: [{t: 'استكشاف', hl: 'accent'}]},
  {from: T.profile + 10, to: T.finale - 4, eyebrow: '05 — PROFILE', title: [{t: 'الملف'}, {t: 'الشخصي', hl: 'accent'}]},
  {from: T.finale + 10, to: T.finale + 136, eyebrow: '06 — OVERVIEW', title: [{t: 'نظرة'}, {t: 'شاملة', hl: 'accent'}]},
];

const bubble = FEED.bubble(1);

/**
 * Creator account shown on the closing card.
 * avatar: path under /public — drop the real profile photo at
 * public/episodes/instagram-ep01/account/avatar.jpg and set it here. null = neutral monogram.
 */
const ACCOUNT = {
  handle: '@sxx.t',
  avatar: null as string | null,
  invite: [{t: 'تابعني', hl: 'brand' as const}, {t: 'للمزيد'}],
  click: T.finale + 294,
};
const tabX = {home: 44, search: 120, reels: 273, profile: 349};
const TAB_Y = 794;

export const instagramEp01: EpisodeConfig = {
  id: 'instagram-ep01',
  fps: FPS,
  durationInFrames: T.end,
  theme: {
    accent: '#0A84FF',
    accentSoft: 'rgba(10, 132, 255, 0.09)',
    brand: {gradient: ['#FA7E1E', '#D62976', '#962FBF', '#4F5BD5'], angle: 90, solid: '#D62976'},
  },
  brand: {
    lockupText: 'Instagram Redesign',
    topLeft: 'CONCEPT STUDY',
    topRight: 'EP. 01 — INSTAGRAM',
    disclaimer: 'Unofficial design concept · Not affiliated with Instagram or Meta',
    icon: ({size, draw}) => <InstagramIcon size={size} draw={draw} />,
  },
  iconFlight: {hookCenter: {x: 540, y: 790}, hookSize: 248, appear: 6, from: 112, to: 148},
  lockup: {from: 134, to: T.finale + 136},
  hook: {from: 0, to: 150, render: makeHook({appear: 4, titles: 30, exit: 108})},

  phone: {
    width: PHONE_W,
    keys: [
      {f: T.phone, ...BASE, cy: BASE.cy + 1250, rx: 16, s: 0.96},
      {f: T.phone + 46, ...BASE, ease: E.out},
      // Reels: device turns toward the annotation cards
      {f: T.reels + 76, ...BASE},
      {f: T.reels + 114, cx: 410, cy: BASE.cy + 10, s: 0.93, rx: 3, ry: 18, ease: E.inOut},
      {f: T.reels + 180, cx: 410, cy: BASE.cy + 10, s: 0.93, rx: 3, ry: 18},
      {f: T.reels + 212, ...BASE, ease: E.inOut},
      // Finale: settle smaller in the centre, then rise above the closing title
      {f: T.finale, ...BASE},
      {f: T.finale + 40, ...BASE, cy: 1000, s: 0.72, ease: E.inOut},
      {f: T.finale + 138, ...BASE, cy: 1000, s: 0.72},
      {f: T.finale + 178, ...BASE, cy: 690, s: 0.46, ease: E.inOut},
      // clears the stage for the account card
      {f: T.finale + 220, ...BASE, cy: 690, s: 0.46},
      {f: T.finale + 250, ...BASE, cy: -520, s: 0.46, rx: -8, ease: E.in},
    ],
  },

  camera: [
    {f: 0, z: 1},
    {f: T.phone + 20, z: 1},
    // slow approach while the app launches
    {f: T.feed + 60, fx: 540, fy: BASE.cy, z: 1.035, cx: 540, cy: 968, ease: E.inOut},
    {f: T.stories - 44, fx: 540, fy: BASE.cy, z: 1.035, cx: 540, cy: 968},
    // push into the stories row, then zoom-through into the story
    cameraZoom(T.stories - 14, {x: 0, y: 98, w: 393, h: 110}, 1.6, g, BASE, {viewY: 1010}),
    cameraReset(T.stories + 24),
    // focus on the progress indicators
    cameraZoom(T.stories + 66, STORY.progress, 1.75, g, BASE, {viewY: 1030}),
    {...cameraZoom(T.stories + 92, STORY.progress, 1.75, g, BASE, {viewY: 1030})},
    cameraReset(T.stories + 114),
    {f: T.explore + 50, z: 1},
    // dynamic zoom into the Explore grid
    cameraZoom(T.explore + 84, EXPLORE.selected, 1.85, g, BASE, {viewY: 1020}),
    {...cameraZoom(T.detail - 2, EXPLORE.selected, 1.85, g, BASE, {viewY: 1020})},
    cameraReset(T.detail + 26),
    {f: T.profile + 4, z: 1},
    // profile header close-up, then pan down to the grid
    cameraZoom(T.profile + 36, PROFILE.header, 1.42, g, BASE, {viewY: 1000}),
    {...cameraZoom(T.profile + 76, PROFILE.header, 1.42, g, BASE, {viewY: 1000})},
    cameraPan(T.profile + 112, 196, 560, 1.16, g, BASE, {viewY: 1010}),
    {...cameraPan(T.profile + 160, 196, 560, 1.16, g, BASE, {viewY: 1010})},
    cameraReset(T.profile + 196),
    {f: T.finale + 160, z: 1},
    {f: T.end, z: 1.035, fx: 540, fy: 980, cx: 540, cy: 980, ease: E.inOut},
  ],

  screens: [
    {id: 'splash', start: T.phone, render: ({start}) => <SplashScreen start={start} />},
    {
      id: 'feed',
      start: T.feed,
      transition: {kind: 'launch', frames: 16},
      render: ({start}) => (
        <FeedScreen
          start={start}
          scroll={[
            {f: T.feed + 70, v: 0},
            {f: T.feed + 142, v: 700, ease: E.out},
            {f: T.feed + 204, v: 700},
            {f: T.feed + 232, v: 0, ease: E.inOut},
          ]}
          likeIndex={1}
          likeAt={T.feed + 172}
          pressBubble={T.stories - 6}
          pressIndex={1}
        />
      ),
    },
    {
      id: 'story-1',
      start: T.stories,
      transition: {kind: 'expand', frames: 24, rect: bubble, radius: 33},
      statusTone: 'light',
      render: ({start}) => <StoryScreen start={start} user="layla.frames" art="ocean" avatar="dunes" seed={5} segments={3} index={1} play={[T.stories + 22, T.story2 + 10]} />,
    },
    {
      id: 'story-2',
      start: T.story2,
      transition: {kind: 'cube', frames: 22},
      statusTone: 'light',
      render: ({start}) => (
        <StoryScreen start={start} user="sara.travels" art="mountains" seed={7} segments={2} index={0} play={[T.story2 + 20, T.reels + 30]} sticker={{text: 'SWISS ALPS', at: T.story2 + 30}} />
      ),
    },
    {id: 'reels', start: T.reels, transition: {kind: 'pushUp', frames: 22}, statusTone: 'light', render: ({start}) => <ReelsScreen start={start} likeAt={T.reels + 58} />},
    {
      id: 'explore',
      start: T.explore,
      transition: {kind: 'tab', frames: 16},
      render: ({start}) => <ExploreScreen start={start} typeAt={T.explore + 14} query="architecture" revealAt={T.explore + 4} pressAt={T.detail - 6} />,
    },
    {id: 'detail', start: T.detail, transition: {kind: 'expand', frames: 24, rect: EXPLORE.selected, radius: 2}, render: ({start}) => <PostDetailScreen start={start} />},
    {id: 'profile', start: T.profile, transition: {kind: 'tab', frames: 16}, render: ({start}) => <ProfileScreen start={start} enterAt={T.profile + 6} tabAt={T.profile + 132} />},
  ],

  overlays: [
    {kind: 'spotlight', from: T.stories - 42, to: T.stories, rect: {x: 4, y: 99, w: 385, h: 104}, radius: 14},
    {kind: 'selection', from: T.stories - 40, to: T.stories - 2, rect: {x: 4, y: 99, w: 385, h: 104}, label: 'Stories'},
    {kind: 'selection', from: T.stories + 62, to: T.stories + 100, rect: {x: 6, y: 50, w: 381, h: 12}, label: 'Progress'},
    {kind: 'spotlight', from: T.explore + 72, to: T.detail, rect: EXPLORE.selected, radius: 3},
    {kind: 'selection', from: T.explore + 76, to: T.detail - 2, rect: EXPLORE.selected, label: 'Selected'},
    {kind: 'selection', from: T.profile + 30, to: T.profile + 80, rect: {x: 8, y: 100, w: 377, h: 102}, label: 'Profile'},
  ],

  cursor: {
    keys: [
      {f: T.feed + 34, x: 980, y: 1760, space: 'canvas'},
      {f: T.feed + 62, x: 250, y: 640},
      {f: T.feed + 70, x: 250, y: 640, arc: 0},
      {f: T.feed + 112, x: 250, y: 300, arc: 0, ease: E.standard},
      {f: T.feed + 156, x: 196, y: 500},
      {f: T.feed + 180, x: 196, y: 500, arc: 0},
      {f: T.stories - 18, x: bubble.x + 33, y: bubble.y + 36, ease: E.inOut},
      {f: T.stories + 16, x: bubble.x + 33, y: bubble.y + 36, arc: 0},
      // swipe to the next story (cursor travels while hidden)
      {f: T.story2 - 24, x: 320, y: 430},
      {f: T.story2 - 8, x: 320, y: 430, arc: 0},
      {f: T.story2 + 8, x: 90, y: 430, arc: 0, ease: E.standard},
      // swipe up into reels
      {f: T.reels - 18, x: 200, y: 620},
      {f: T.reels - 12, x: 200, y: 620, arc: 0},
      {f: T.reels + 4, x: 200, y: 300, arc: 0, ease: E.standard},
      // double-tap to like
      {f: T.reels + 40, x: 180, y: 380},
      {f: T.reels + 70, x: 180, y: 380, arc: 0},
      // back for the tab bar → Explore
      {f: T.explore - 30, x: 300, y: 660},
      {f: T.explore - 6, x: tabX.search, y: TAB_Y},
      {f: T.explore + 2, x: tabX.search, y: TAB_Y, arc: 0},
      {f: T.explore + 40, x: 270, y: 620},
      {f: T.explore + 60, x: 270, y: 620, arc: 0},
      {f: T.detail - 14, x: EXPLORE.selected.x + 70, y: EXPLORE.selected.y + 68},
      {f: T.detail + 30, x: EXPLORE.selected.x + 70, y: EXPLORE.selected.y + 68, arc: 0},
      {f: T.profile - 6, x: tabX.profile, y: TAB_Y},
      {f: T.profile + 90, x: tabX.profile, y: TAB_Y, arc: 0},
      {f: T.profile + 126, x: PROFILE.tabs.reels.x + 4, y: PROFILE.tabs.reels.y + 2},
      {f: T.profile + 170, x: PROFILE.tabs.reels.x + 4, y: PROFILE.tabs.reels.y + 2, arc: 0},
      {f: T.profile + 196, x: 990, y: 1500, space: 'canvas'},
      // closing: press Follow on the account card
      {f: T.finale + 262, x: 960, y: 1790, space: 'canvas'},
      {f: T.finale + 288, x: 566, y: 1208, space: 'canvas'},
      {f: T.finale + 320, x: 566, y: 1208, space: 'canvas', arc: 0},
      {f: T.finale + 350, x: 770, y: 1420, space: 'canvas'},
    ],
    clicks: [T.feed + 168, T.feed + 175, T.stories - 6, T.reels + 50, T.reels + 57, T.explore - 2, T.detail - 6, T.profile - 2, T.profile + 130, ACCOUNT.click],
    holds: [
      [T.feed + 70, T.feed + 112],
      [T.story2 - 8, T.story2 + 8],
      [T.reels - 12, T.reels + 4],
    ],
    visible: [
      {f: T.feed + 30, v: 0},
      {f: T.feed + 42, v: 1},
      {f: T.stories + 18, v: 1},
      {f: T.stories + 26, v: 0},
      {f: T.story2 - 24, v: 0},
      {f: T.story2 - 16, v: 1},
      {f: T.reels + 72, v: 1},
      {f: T.reels + 82, v: 0},
      {f: T.explore - 34, v: 0},
      {f: T.explore - 24, v: 1},
      {f: T.profile + 4, v: 1},
      {f: T.profile + 12, v: 0},
      {f: T.profile + 96, v: 0},
      {f: T.profile + 106, v: 1},
      {f: T.profile + 186, v: 1},
      {f: T.profile + 198, v: 0},
      {f: T.finale + 258, v: 0},
      {f: T.finale + 268, v: 1},
    ],
  },

  sections,

  pill: {
    visible: [
      {f: T.feed + 20, v: 0},
      {f: T.feed + 34, v: 1},
      {f: T.reels + 70, v: 1},
      {f: T.reels + 82, v: 0},
      {f: T.reels + 206, v: 0},
      {f: T.reels + 218, v: 1},
      {f: T.finale - 4, v: 1},
      {f: T.finale + 8, v: 0},
    ],
    label: (f) => {
      const i = [T.feed, T.stories, T.reels, T.explore, T.profile].filter((a) => f >= a).length;
      return {ar: 'تصميم مقترح', en: `Concept ${String(Math.max(1, i)).padStart(2, '0')}/05`};
    },
  },

  callouts: [
    {from: T.reels + 104, to: T.reels + 176, anchor: REELS.heart, card: {x: 748, y: 860}, icon: <IcHeart size={30} filled />, value: '24.7K', label: 'LIKES'},
    {from: T.reels + 112, to: T.reels + 178, anchor: REELS.comment, card: {x: 748, y: 1000}, icon: <IcComment size={30} color="#2B303B" />, value: '318', label: 'COMMENTS'},
    {from: T.reels + 120, to: T.reels + 180, anchor: REELS.share, card: {x: 748, y: 1140}, icon: <IcSend size={29} color="#2B303B" />, value: '1,204', label: 'SHARES'},
  ],

  finale: {
    from: T.finale,
    render: makeFinale({
      from: T.finale,
      cardsOut: T.finale + 132,
      titles: T.finale + 160,
      titlesOut: T.finale + 222,
      follow: {from: T.finale + 236, click: ACCOUNT.click, handle: ACCOUNT.handle, avatar: ACCOUNT.avatar, invite: ACCOUNT.invite},
    }),
  },

  audio: {voiceover: 'episodes/instagram-ep01/audio/voiceover-placeholder.m4a'},
  captions: captions as EpisodeConfig['captions'],
};

export const IG_THEME_GRADIENT = IG_GRADIENT;
