import React from 'react';

// Original line-icon set drawn on a 24×24 grid (stroke-based, rounded), in the spirit of
// the platform's interface conventions.

type IP = {size?: number; color?: string; fill?: string; sw?: number; style?: React.CSSProperties};
const Svg: React.FC<IP & {children: React.ReactNode}> = ({size = 24, color = '#000', sw = 1.9, style, children}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={sw} strokeLinecap="round" strokeLinejoin="round" style={style}>
    {children}
  </svg>
);

export const IcHome: React.FC<IP & {active?: boolean}> = ({active, ...p}) => (
  <Svg {...p}>
    <path d="M3.5 10.2 12 3.6l8.5 6.6V20a1 1 0 0 1-1 1h-5v-6.2h-5V21h-5a1 1 0 0 1-1-1z" fill={active ? p.color ?? '#000' : 'none'} />
    {active && <path d="M9.6 21v-6.2h4.8V21" stroke={p.fill ?? '#fff'} />}
  </Svg>
);
export const IcSearch: React.FC<IP & {active?: boolean}> = ({active, ...p}) => (
  <Svg {...p} sw={active ? 2.6 : p.sw}>
    <circle cx="10.8" cy="10.8" r="7" />
    <path d="m16 16 4.8 4.8" />
  </Svg>
);
export const IcPlus: React.FC<IP> = (p) => (
  <Svg {...p}>
    <rect x="3" y="3" width="18" height="18" rx="5" />
    <path d="M12 8v8M8 12h8" />
  </Svg>
);
export const IcReels: React.FC<IP & {active?: boolean}> = ({active, ...p}) => (
  <Svg {...p}>
    <rect x="3" y="3" width="18" height="18" rx="5" fill={active ? p.color ?? '#000' : 'none'} />
    <path d="M3 8.5h18M8.2 3l2.6 5.5M14 3l2.6 5.5" stroke={active ? p.fill ?? '#fff' : p.color ?? '#000'} />
    <path d="M10 11.6v5.2l4.4-2.6z" fill={active ? p.fill ?? '#fff' : p.color ?? '#000'} stroke="none" />
  </Svg>
);
export const IcHeart: React.FC<IP & {filled?: boolean}> = ({filled, ...p}) => (
  <Svg {...p}>
    <path d="M12 20.3s-7.8-4.6-8.9-10A4.9 4.9 0 0 1 12 6.9a4.9 4.9 0 0 1 8.9 3.4c-1.1 5.4-8.9 10-8.9 10z" fill={filled ? p.fill ?? '#FF3040' : 'none'} stroke={filled ? p.fill ?? '#FF3040' : p.color ?? '#000'} />
  </Svg>
);
export const IcComment: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M20.4 11.6a8.3 8.3 0 0 1-12.2 7.3L3.6 20.4l1.5-4.5a8.3 8.3 0 1 1 15.3-4.3z" />
  </Svg>
);
export const IcSend: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M21 3 9.6 13.4M21 3l-6.6 18-4.8-7.6L3 9.6z" />
  </Svg>
);
export const IcBookmark: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M18.5 21 12 15.2 5.5 21V4.5a1.5 1.5 0 0 1 1.5-1.5h10a1.5 1.5 0 0 1 1.5 1.5z" />
  </Svg>
);
export const IcMore: React.FC<IP & {vertical?: boolean}> = ({vertical, ...p}) => (
  <Svg {...p}>
    {(vertical ? [[12, 5], [12, 12], [12, 19]] : [[5, 12], [12, 12], [19, 12]]).map(([x, y], i) => (
      <circle key={i} cx={x} cy={y} r="1.3" fill={p.color ?? '#000'} stroke="none" />
    ))}
  </Svg>
);
export const IcCamera: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M3 8.6A2.6 2.6 0 0 1 5.6 6h1.8l1.6-2.4h6l1.6 2.4h1.8A2.6 2.6 0 0 1 21 8.6v8.8a2.6 2.6 0 0 1-2.6 2.6H5.6A2.6 2.6 0 0 1 3 17.4z" />
    <circle cx="12" cy="12.6" r="3.8" />
  </Svg>
);
export const IcChevron: React.FC<IP & {dir?: 'down' | 'left' | 'right'}> = ({dir = 'down', ...p}) => (
  <Svg {...p}>
    <path d={dir === 'down' ? 'm6 9 6 6 6-6' : dir === 'left' ? 'm15 5-7 7 7 7' : 'm9 5 7 7-7 7'} />
  </Svg>
);
export const IcGrid: React.FC<IP> = (p) => (
  <Svg {...p}>
    <rect x="3" y="3" width="18" height="18" rx="2" />
    <path d="M9 3v18M15 3v18M3 9h18M3 15h18" />
  </Svg>
);
export const IcTag: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M10 18.5H5.5a2.5 2.5 0 0 1-2.5-2.5V5.5A2.5 2.5 0 0 1 5.5 3h13A2.5 2.5 0 0 1 21 5.5V16a2.5 2.5 0 0 1-2.5 2.5H14L12 21z" />
    <circle cx="12" cy="9.2" r="2.6" />
    <path d="M7.4 16a5 5 0 0 1 9.2 0" />
  </Svg>
);
export const IcMusic: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M9 18V5.5l11-2V16" />
    <circle cx="6.5" cy="18" r="2.5" />
    <circle cx="17.5" cy="16" r="2.5" />
  </Svg>
);
export const IcClose: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M5 5l14 14M19 5 5 19" />
  </Svg>
);
export const IcMenu: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M4 6h16M4 12h16M4 18h16" />
  </Svg>
);
export const IcPin: React.FC<IP> = (p) => (
  <Svg {...p}>
    <path d="M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11z" />
    <circle cx="12" cy="10" r="2.4" />
  </Svg>
);
export const IcPersonAdd: React.FC<IP> = (p) => (
  <Svg {...p}>
    <circle cx="10" cy="8" r="4" />
    <path d="M3 20a7 7 0 0 1 12.5-4.3M19 14v6M16 17h6" />
  </Svg>
);
export const Verified: React.FC<{size?: number}> = ({size = 14}) => (
  <svg width={size} height={size} viewBox="0 0 24 24">
    <path d="M12 1.8l2.5 1.9 3.1-.2 1 3 2.6 1.7-.8 3 1.3 2.9-2.4 2 -.4 3.1-3.1.5L12 22.2l-2.6-1.6-3.1-.5-.4-3.1-2.4-2 1.3-2.9-.8-3 2.6-1.7 1-3 3.1.2z" fill="#0095F6" />
    <path d="m8 12.2 2.7 2.7 5.4-5.6" fill="none" stroke="#fff" strokeWidth={2.2} strokeLinecap="round" strokeLinejoin="round" />
  </svg>
);
