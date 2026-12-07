import React, {createContext, useContext} from 'react';
import {baseTheme, Theme} from '../theme/tokens';

const Ctx = createContext<Theme>(baseTheme);
export const ThemeProvider: React.FC<{theme: Theme; children: React.ReactNode}> = ({theme, children}) => (
  <Ctx.Provider value={theme}>{children}</Ctx.Provider>
);
export const useTheme = () => useContext(Ctx);
