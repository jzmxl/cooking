import Ionicons from '@expo/vector-icons/Ionicons';
import { Image } from 'expo-image';
import { ComponentProps, ReactNode } from 'react';
import { Alert, Platform, Pressable, StyleProp, StyleSheet, Text, TextStyle, View, ViewStyle } from 'react-native';
import { platform } from '../platform';

/** Enamel kitchenware: white, a cobalt rim, one tomato accent. */
export const C = { bg: '#EFF3F6', white: '#FFFFFF', ink: '#14233D', soft: '#53627A', line: '#D3DCE6', cobalt: '#1F4598', pale: '#E1E9F7', tomato: '#C93A28' };
export const rounded = Platform.select({ ios: 'ui-rounded', default: 'system-ui' });

type IconName = ComponentProps<typeof Ionicons>['name'];
export const Icon = ({ name, size = 22, color = C.cobalt }: { name: IconName; size?: number; color?: string }) => <Ionicons name={name} size={size} color={color} />;

export function T({ kind = 'body', style, children, ...rest }: { kind?: keyof typeof type; style?: StyleProp<TextStyle>; children: ReactNode } & ComponentProps<typeof Text>) {
  return <Text style={[type[kind], style]} {...rest}>{children}</Text>;
}
export const type = StyleSheet.create({
  title: { fontFamily: rounded, fontSize: 30, lineHeight: 36, fontWeight: '700', color: C.ink },
  heading: { fontFamily: rounded, fontSize: 20, lineHeight: 26, fontWeight: '700', color: C.ink },
  card: { fontFamily: rounded, fontSize: 16, lineHeight: 21, fontWeight: '600', color: C.ink },
  body: { fontSize: 17, lineHeight: 25, color: C.ink },
  small: { fontSize: 14, lineHeight: 20, color: C.soft },
});

export function Button({ label, icon, onPress, look = 'solid', disabled, style }: { label: string; icon?: IconName; onPress: () => void; look?: 'solid' | 'pale' | 'danger'; disabled?: boolean; style?: StyleProp<ViewStyle> }) {
  const color = look === 'solid' ? C.white : look === 'danger' ? C.tomato : C.cobalt;
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} accessibilityState={{ disabled }} disabled={disabled} onPress={onPress}
      style={({ pressed }) => [s.button, { backgroundColor: look === 'solid' ? C.cobalt : look === 'pale' ? C.pale : 'transparent', opacity: disabled ? 0.4 : pressed ? 0.7 : 1 }, style]}>
      {icon && <Icon name={icon} size={20} color={color} />}
      <Text style={{ fontFamily: rounded, fontSize: 17, fontWeight: '600', color }}>{label}</Text>
    </Pressable>
  );
}

export function IconButton({ icon, label, onPress, color, disabled, on }: { icon: IconName; label: string; onPress: () => void; color?: string; disabled?: boolean; on?: boolean }) {
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} accessibilityState={{ disabled, selected: on }} disabled={disabled} onPress={onPress}
      style={({ pressed }) => [s.icon, { opacity: disabled ? 0.3 : pressed ? 0.5 : 1 }]}>
      <Icon name={icon} color={color} size={24} />
    </Pressable>
  );
}

export function Stepper({ value, onChange }: { value: number; onChange: (n: number) => void }) {
  return (
    <View style={s.stepper}>
      <IconButton icon="remove-circle-outline" label="Fewer servings" disabled={value <= 1} onPress={() => onChange(Math.max(1, Math.ceil(value) - 1))} />
      <T style={{ fontWeight: '600' }}>{`${value} ${value === 1 ? 'serving' : 'servings'}`}</T>
      <IconButton icon="add-circle-outline" label="More servings" disabled={value >= 99} onPress={() => onChange(Math.floor(value) + 1)} />
    </View>
  );
}

export const Photo = ({ name, style, label }: { name: string; style?: StyleProp<ViewStyle>; label?: string }) => (
  <View style={[{ overflow: 'hidden', borderRadius: 14, backgroundColor: C.line }, style]}>
    <Image source={{ uri: platform.photos.uri(name) }} contentFit="cover" style={{ width: '100%', height: '100%' }} accessibilityLabel={label} />
  </View>
);

/** Shown where there's no photo yet: an empty enamel plate. */
export const Plate = ({ size }: { size: number }) => (
  <View style={{ width: size, height: size, borderRadius: size, borderWidth: size / 22, borderColor: C.cobalt, backgroundColor: C.white, alignItems: 'center', justifyContent: 'center' }}>
    <View style={{ width: size * 0.62, height: size * 0.62, borderRadius: size, borderWidth: 1.5, borderColor: C.line }} />
  </View>
);

type Choice = { label: string; danger?: boolean; run: () => void };
export function choose(title: string, message: string | undefined, choices: Choice[]) {
  if (Platform.OS === 'web') return choices[0].run();
  Alert.alert(title, message, [...choices.map((c) => ({ text: c.label, style: c.danger ? ('destructive' as const) : ('default' as const), onPress: c.run })), { text: 'Cancel', style: 'cancel' }]);
}
export const tell = (title: string, message?: string) => (Platform.OS === 'web' ? console.log(title, message) : Alert.alert(title, message));
export const messageOf = (e: unknown) => (e instanceof Error ? e.message : String(e));

export function choosePhoto(title: string, many: boolean, done: (names: string[]) => void, more: Choice[] = []) {
  const pick = (from: 'camera' | 'library') => async () => {
    try {
      const names = await platform.photos.pick(from, many);
      if (names.length) done(names);
    } catch (e) {
      tell("Couldn't add that photo", messageOf(e));
    }
  };
  choose(title, undefined, [{ label: 'Take photo', run: pick('camera') }, { label: 'Choose from library', run: pick('library') }, ...more]);
}

const s = StyleSheet.create({
  button: { minHeight: 50, borderRadius: 25, paddingHorizontal: 20, flexDirection: 'row', gap: 8, alignItems: 'center', justifyContent: 'center' },
  icon: { width: 44, height: 44, alignItems: 'center', justifyContent: 'center' },
  stepper: { flexDirection: 'row', alignItems: 'center', alignSelf: 'flex-start', marginLeft: -11 },
});
