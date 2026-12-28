import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { useEffect } from 'react';
import { C, rounded } from '../ui/kit';

export default function Layout() {
  useEffect(() => {
    // Only in the build that the automated check makes; see scripts/simulator-check.sh.
    if (process.env.EXPO_PUBLIC_SELF_TEST === '1') void import('../platform/selfTest').then((m) => m.selfTest());
  }, []);
  return (
    <>
      <StatusBar style="dark" />
      <Stack screenOptions={{ headerStyle: { backgroundColor: C.bg }, headerShadowVisible: false, headerTintColor: C.cobalt, headerTitleStyle: { fontFamily: rounded, color: C.ink }, headerBackButtonDisplayMode: 'minimal', contentStyle: { backgroundColor: C.bg } }}>
        <Stack.Screen name="index" options={{ headerShown: false }} />
        <Stack.Screen name="recipe/[id]" options={{ title: '' }} />
        <Stack.Screen name="draft" options={{ title: 'Recipe' }} />
        <Stack.Screen name="video" options={{ title: 'From a video' }} />
        <Stack.Screen name="cook/[id]" options={{ headerShown: false, presentation: 'fullScreenModal' }} />
        <Stack.Screen name="settings" options={{ title: 'Settings' }} />
      </Stack>
    </>
  );
}
