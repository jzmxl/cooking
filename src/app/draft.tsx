import { useHeaderHeight } from 'expo-router/react-navigation';
import { Redirect, router, Stack } from 'expo-router';
import { ReactNode, useState } from 'react';
import { ActivityIndicator, KeyboardAvoidingView, ScrollView, StyleSheet, TextInput, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Recipe, Step } from '../core/recipe';
import { Button, C, choosePhoto, IconButton, Photo, rounded, Stepper, T } from '../ui/kit';
import { Draft, library, useLibrary } from '../ui/library';

export default function DraftScreen() {
  const { draft, asking, error } = useLibrary();
  const headerHeight = useHeaderHeight();
  if (!draft) return <Redirect href="/" />;
  const { recipe } = draft;
  const empty = !recipe.title.trim() && !recipe.ingredients.some((i) => i.trim()) && !recipe.steps.length;
  const save = () => {
    const isNew = draft.isNew;
    const id = library.save();
    if (isNew && id) router.replace({ pathname: '/recipe/[id]', params: { id } });
    else router.back();
  };
  return (
    <KeyboardAvoidingView behavior="padding" keyboardVerticalOffset={headerHeight} style={{ flex: 1 }}>
      <Stack.Screen options={{ title: draft.isNew ? 'New recipe' : 'Edit recipe', headerRight: () => <Button label="Save" look="pale" disabled={empty || asking} onPress={save} style={{ minHeight: 36, paddingHorizontal: 16 }} /> }} />
      <ScrollView keyboardDismissMode="interactive" keyboardShouldPersistTaps="handled" contentContainerStyle={{ padding: 16, gap: 20, paddingBottom: 32 }}>
        {empty && draft.isNew && (
          <View style={{ gap: 6, paddingVertical: 8 }}>
            <T kind="title">What are we cooking?</T>
            <T kind="small">Tell Claude your idea or add photos in the box below. To write it yourself, just fill this in.</T>
            <Button label="From a video" icon="videocam-outline" look="pale" disabled={asking} onPress={() => router.push('/video')} style={{ marginTop: 8 }} />
          </View>
        )}
        <View key={draft.revision} style={{ gap: 20, opacity: asking ? 0.5 : 1 }} pointerEvents={asking ? 'none' : 'auto'}>
          <Form recipe={recipe} />
        </View>
        <Button label={draft.isNew ? 'Discard recipe' : 'Discard changes'} look="danger" onPress={() => library.askDiscard(() => router.back())} />
      </ScrollView>
      <Composer draft={draft} asking={asking} error={error} />
    </KeyboardAvoidingView>
  );
}

const Field = ({ label, children }: { label: string; children: ReactNode }) => (
  <View style={{ gap: 6 }}>
    <T kind="heading">{label}</T>
    {children}
  </View>
);

function Form({ recipe }: { recipe: Recipe }) {
  const [tags, setTags] = useState(recipe.tags.join(', '));
  const setSteps = (steps: Step[]) => library.edit({ steps });
  const change = (i: number, step: Partial<Step>) => setSteps(recipe.steps.map((x, k) => (k === i ? { ...x, ...step } : x)));
  const move = (i: number, by: number) => {
    const next = [...recipe.steps];
    next.splice(i + by, 0, ...next.splice(i, 1));
    setSteps(next);
  };
  return (
    <>
      <View style={{ flexDirection: 'row', gap: 12 }}>
        <TextInput value={recipe.title} onChangeText={(title) => library.edit({ title })} placeholder="Name" placeholderTextColor={C.soft} accessibilityLabel="Name" multiline submitBehavior="blurAndSubmit" style={[s.box, { flex: 1, fontFamily: rounded, fontSize: 20, fontWeight: '700' }]} />
        <PhotoSlot photo={recipe.cover} label="Cover photo" onChange={(cover) => library.edit({ cover })} />
      </View>
      <TextInput value={recipe.description} onChangeText={(description) => library.edit({ description })} placeholder="A line about it (optional)" placeholderTextColor={C.soft} accessibilityLabel="Description" multiline style={s.box} />
      <Stepper value={recipe.servings} onChange={(servings) => library.edit({ servings })} />
      <Field label="Ingredients">
        <TextInput value={recipe.ingredients.join('\n')} onChangeText={(t) => library.edit({ ingredients: t.split('\n') })} placeholder={'One per line, such as\n200 g chicken thighs\n2 tbsp white miso'} placeholderTextColor={C.soft} accessibilityLabel="Ingredients, one per line" multiline scrollEnabled={false} style={[s.box, { minHeight: 110 }]} />
      </Field>
      <Field label="Steps">
        <View style={{ gap: 12 }}>
          {recipe.steps.map((step, i) => (
            <View key={i} style={s.step}>
              <View style={{ flexDirection: 'row', gap: 12 }}>
                <View style={{ flex: 1 }}>
                  <T kind="small" style={{ fontWeight: '700', color: C.cobalt }}>{`Step ${i + 1}`}</T>
                  <TextInput value={step.text} onChangeText={(text) => change(i, { text })} placeholder="What to do" placeholderTextColor={C.soft} accessibilityLabel={`Step ${i + 1}`} multiline scrollEnabled={false} style={s.stepText} />
                </View>
                <PhotoSlot photo={step.photo} label={`Photo for step ${i + 1}`} onChange={(photo) => change(i, { photo })} />
              </View>
              <View style={{ flexDirection: 'row', justifyContent: 'flex-end', marginBottom: -6 }}>
                <IconButton icon="arrow-up" label={`Move step ${i + 1} up`} disabled={i === 0} onPress={() => move(i, -1)} />
                <IconButton icon="arrow-down" label={`Move step ${i + 1} down`} disabled={i === recipe.steps.length - 1} onPress={() => move(i, 1)} />
                <IconButton icon="trash-outline" label={`Delete step ${i + 1}`} color={C.soft} onPress={() => setSteps(recipe.steps.filter((_, k) => k !== i))} />
              </View>
            </View>
          ))}
          <Button label="Add step" icon="add" look="pale" onPress={() => setSteps([...recipe.steps, { text: '', photo: null }])} />
        </View>
      </Field>
      <Field label="Tags">
        <TextInput value={tags} onChangeText={(t) => { setTags(t); library.edit({ tags: t.split(',') }); }} placeholder="chicken, weeknight" placeholderTextColor={C.soft} accessibilityLabel="Tags, separated by commas" autoCapitalize="none" style={s.box} />
      </Field>
    </>
  );
}

function PhotoSlot({ photo, label, onChange }: { photo: string | null; label: string; onChange: (p: string | null) => void }) {
  const open = () => choosePhoto(label, false, ([p]) => onChange(p), photo ? [{ label: 'Remove photo', danger: true, run: () => onChange(null) }] : []);
  return (
    <View>
      {photo ? <Photo name={photo} style={s.slot} /> : <View style={[s.slot, { borderWidth: 1.5, borderStyle: 'dashed', borderColor: C.cobalt }]} />}
      <View style={[s.slot, { position: 'absolute', alignItems: 'center', justifyContent: 'center' }]}>
        <IconButton icon={photo ? 'ellipsis-horizontal-circle' : 'camera-outline'} color={photo ? C.white : C.cobalt} label={photo ? `Change: ${label}` : `Add: ${label}`} onPress={open} />
      </View>
    </View>
  );
}

function Composer({ draft, asking, error }: { draft: Draft; asking: boolean; error: string | null }) {
  const insets = useSafeAreaInsets();
  const { message, attached } = draft;
  const needsKey = error?.includes('in Settings');
  return (
    <View style={[s.composer, { paddingBottom: Math.max(insets.bottom, 12) }]}>
      {error ? (
        <View style={{ gap: 4 }}>
          <T kind="small" accessibilityLiveRegion="polite" style={{ color: C.tomato, fontWeight: '600' }}>{error}</T>
          {needsKey && <Button label="Open Settings" look="pale" onPress={() => router.push('/settings')} />}
        </View>
      ) : draft.reply && !asking ? (
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
          <T kind="small" accessibilityLiveRegion="polite" style={{ flex: 1, color: C.ink }}>{draft.reply}</T>
          {draft.undo.length > 0 && <Button label="Undo" look="pale" onPress={library.undo} style={{ minHeight: 36, paddingHorizontal: 14 }} />}
        </View>
      ) : null}
      {attached.length > 0 && (
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
          {attached.map((p) => (
            <View key={p}>
              <Photo name={p} style={{ width: 64, height: 64 }} />
              <View style={{ position: 'absolute', top: -8, right: -8 }}>
                <IconButton icon="close-circle" color={C.white} label="Remove photo" disabled={asking} onPress={() => library.compose({ attached: attached.filter((x) => x !== p) })} />
              </View>
            </View>
          ))}
        </ScrollView>
      )}
      <View style={s.ask}>
        <IconButton icon="images-outline" label="Add photos for Claude" disabled={asking || attached.length >= 10} onPress={() => choosePhoto('Show Claude a photo', true, (names) => library.compose({ attached: [...attached, ...names].slice(0, 10) }))} />
        <TextInput value={message} onChangeText={(t) => library.compose({ message: t })} editable={!asking} multiline placeholder={draft.earlier.length || !draft.isNew ? 'Ask for a change' : 'Describe what you fancy'} placeholderTextColor={C.soft} accessibilityLabel="Message to Claude" style={s.message} />
        {asking ? (
          <View style={{ flexDirection: 'row', alignItems: 'center' }}>
            <ActivityIndicator color={C.cobalt} />
            <IconButton icon="stop-circle" label="Stop Claude" onPress={library.stop} />
          </View>
        ) : (
          <IconButton icon="arrow-up-circle" label="Send to Claude" disabled={!message.trim() && !attached.length} onPress={() => void library.ask()} />
        )}
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  box: { backgroundColor: C.white, borderWidth: 1, borderColor: C.line, borderRadius: 14, paddingHorizontal: 14, paddingVertical: 12, fontSize: 17, lineHeight: 24, color: C.ink, textAlignVertical: 'top' },
  step: { backgroundColor: C.white, borderWidth: 1, borderColor: C.line, borderRadius: 14, padding: 14 },
  stepText: { fontSize: 17, lineHeight: 24, color: C.ink, paddingVertical: 4, minHeight: 56, textAlignVertical: 'top' },
  slot: { width: 84, height: 84, borderRadius: 14 },
  composer: { borderTopWidth: 1, borderColor: C.line, backgroundColor: C.white, paddingHorizontal: 12, paddingTop: 12, gap: 10 },
  ask: { flexDirection: 'row', alignItems: 'flex-end', borderWidth: 1.5, borderColor: C.cobalt, borderRadius: 24, paddingHorizontal: 2 },
  message: { flex: 1, fontSize: 17, lineHeight: 22, maxHeight: 120, paddingTop: 11, paddingBottom: 11, color: C.ink },
});
