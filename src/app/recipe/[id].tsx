import { Redirect, router, Stack, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { KeyboardAvoidingView, Linking, ScrollView, StyleSheet, TextInput, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Recipe } from '../../core/recipe';
import { scaleLine } from '../../core/scale';
import { Button, C, choose, IconButton, Photo, Stepper, T, tell } from '../../ui/kit';
import { library, useLibrary } from '../../ui/library';
import { startDraft } from '../../ui/startDraft';

export default function RecipeScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const recipe = useLibrary().recipes.find((r) => r.id === id);
  // Keyed on servings, so that an edited recipe starts again from its own amount.
  return recipe ? <Page key={recipe.servings} recipe={recipe} /> : <Redirect href="/" />;
}

function Page({ recipe }: { recipe: Recipe }) {
  const [servings, setServings] = useState(recipe.servings);
  const insets = useSafeAreaInsets();
  const factor = servings / recipe.servings;
  const remove = () =>
    choose('Delete this recipe?', 'Its photos go too. This can’t be undone.', [{ label: 'Delete', danger: true, run: () => { router.back(); library.remove(recipe.id); } }]);
  return (
    <KeyboardAvoidingView behavior="padding" keyboardVerticalOffset={insets.top + 44} style={{ flex: 1 }}>
      <Stack.Screen
        options={{
          headerRight: () => (
            <View style={{ flexDirection: 'row' }}>
              <IconButton icon={recipe.wantToTry ? 'bookmark' : 'bookmark-outline'} on={recipe.wantToTry} label="Want to try" onPress={() => library.mark(recipe.id, { wantToTry: !recipe.wantToTry })} />
              <IconButton icon={recipe.favourite ? 'heart' : 'heart-outline'} on={recipe.favourite} color={C.tomato} label="Favourite" onPress={() => library.mark(recipe.id, { favourite: !recipe.favourite })} />
              <IconButton icon="create-outline" label="Edit recipe" onPress={() => startDraft(recipe)} />
            </View>
          ),
        }}
      />
      <ScrollView keyboardDismissMode="interactive" contentContainerStyle={{ padding: 16, gap: 24, paddingBottom: insets.bottom + 90 }}>
        <View style={{ gap: 12 }}>
          {recipe.cover && <Photo name={recipe.cover} label={recipe.title} style={{ aspectRatio: 1.35 }} />}
          <T kind="title" accessibilityRole="header">{recipe.title}</T>
          {!!recipe.description && <T style={{ color: C.soft }}>{recipe.description}</T>}
          {recipe.tags.length > 0 && <T kind="small" style={{ color: C.cobalt, fontWeight: '600' }}>{recipe.tags.join(', ')}</T>}
          {recipe.source && <Button label="Watch the original" icon="play-circle-outline" look="pale" onPress={() => void Linking.openURL(recipe.source!).catch(() => tell("Couldn't open the link", recipe.source!))} />}
        </View>

        {recipe.ingredients.length > 0 && (
          <View style={s.panel}>
            <T kind="heading">Ingredients</T>
            <Stepper value={servings} onChange={setServings} />
            {recipe.ingredients.map((line, i) => (
              <View key={i} style={[s.line, i === 0 && { borderTopWidth: 0 }]}><T>{scaleLine(line, factor)}</T></View>
            ))}
          </View>
        )}

        {recipe.steps.length > 0 && (
          <View style={{ gap: 20 }}>
            <T kind="heading">Steps</T>
            {recipe.steps.map((step, i) => (
              <View key={i} style={{ flexDirection: 'row', gap: 12 }}>
                <View style={s.number}><T kind="small" style={{ color: C.cobalt, fontWeight: '700' }}>{i + 1}</T></View>
                <View style={{ flex: 1, gap: 10 }}>
                  {!!step.text && <T>{step.text}</T>}
                  {step.photo && <Photo name={step.photo} label={`Step ${i + 1}`} style={{ aspectRatio: 1.35 }} />}
                </View>
              </View>
            ))}
          </View>
        )}

        <View style={{ gap: 6 }}>
          <T kind="heading">Notes</T>
          <TextInput value={recipe.notes} onChangeText={(notes) => library.mark(recipe.id, { notes })} placeholder="Less salt next time…" placeholderTextColor={C.soft} accessibilityLabel="Notes" multiline scrollEnabled={false} style={s.notes} />
        </View>
        <Button label="Delete recipe" look="danger" onPress={remove} />
      </ScrollView>
      {recipe.steps.length > 0 && (
        <Button label="Start cooking" icon="flame-outline" style={{ position: 'absolute', alignSelf: 'center', bottom: insets.bottom + 16, paddingHorizontal: 28, boxShadow: '0 6px 18px rgba(20,35,61,0.25)' }}
          onPress={() => router.push({ pathname: '/cook/[id]', params: { id: recipe.id, servings: String(servings) } })} />
      )}
    </KeyboardAvoidingView>
  );
}

const s = StyleSheet.create({
  panel: { backgroundColor: C.white, borderRadius: 16, borderWidth: 1, borderColor: C.line, padding: 16 },
  line: { paddingVertical: 9, borderTopWidth: 1, borderColor: C.line },
  number: { width: 32, height: 32, borderRadius: 16, borderWidth: 2, borderColor: C.cobalt, backgroundColor: C.white, alignItems: 'center', justifyContent: 'center' },
  notes: { backgroundColor: C.white, borderWidth: 1, borderColor: C.line, borderRadius: 14, padding: 14, fontSize: 17, lineHeight: 24, color: C.ink, minHeight: 90, textAlignVertical: 'top' },
});
