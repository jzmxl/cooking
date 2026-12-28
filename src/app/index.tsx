import { router } from 'expo-router';
import { useMemo, useState } from 'react';
import { FlatList, Pressable, StyleSheet, TextInput, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { coverOf, Filter, Recipe, search } from '../core/recipe';
import { Button, C, Icon, IconButton, Photo, Plate, T } from '../ui/kit';
import { library, useLibrary } from '../ui/library';
import { startDraft } from '../ui/startDraft';

const FILTERS: [Filter, string][] = [['all', 'All'], ['favourites', 'Favourites'], ['try', 'Want to try']];

export default function Home() {
  const { recipes, draft } = useLibrary();
  const [query, setQuery] = useState('');
  const [filter, setFilter] = useState<Filter>('all');
  const insets = useSafeAreaInsets();
  const found = useMemo(() => search(recipes, query, filter), [recipes, query, filter]);

  return (
    <View style={{ flex: 1, paddingTop: insets.top }}>
      <View style={s.top}>
        <T kind="title" accessibilityRole="header">Recipes</T>
        <IconButton icon="settings-outline" label="Settings" onPress={() => router.push('/settings')} />
      </View>
      <View style={s.search}>
        <Icon name="search" size={20} color={C.soft} />
        <TextInput value={query} onChangeText={setQuery} placeholder="Name, ingredient or tag" placeholderTextColor={C.soft} style={s.input} autoCorrect={false} clearButtonMode="while-editing" returnKeyType="search" accessibilityLabel="Search recipes" />
      </View>
      <View style={s.filters}>
        {FILTERS.map(([f, label]) => (
          <Pressable key={f} accessibilityRole="button" accessibilityState={{ selected: f === filter }} onPress={() => setFilter(f)} hitSlop={6} style={[s.chip, f === filter && { backgroundColor: C.cobalt, borderColor: C.cobalt }]}>
            <T kind="small" style={{ fontWeight: '600', color: f === filter ? C.white : C.ink }}>{label}</T>
          </Pressable>
        ))}
      </View>
      <FlatList
        data={found}
        numColumns={2}
        keyExtractor={(r) => r.id}
        keyboardDismissMode="on-drag"
        keyboardShouldPersistTaps="handled"
        columnWrapperStyle={{ gap: 12 }}
        contentContainerStyle={{ padding: 16, paddingBottom: insets.bottom + 100, gap: 12 }}
        ListHeaderComponent={draft ? <Unsaved title={draft.recipe.title} /> : undefined}
        ListEmptyComponent={<Empty none={!recipes.length} query={query} />}
        renderItem={({ item }) => <Card recipe={item} />}
      />
      <Button label="New recipe" icon="add" onPress={() => startDraft()} style={[s.add, { bottom: insets.bottom + 16 }]} />
    </View>
  );
}

function Unsaved({ title }: { title: string }) {
  return (
    <Pressable accessibilityRole="button" onPress={() => router.push('/draft')} style={s.unsaved}>
      <Icon name="create-outline" />
      <View style={{ flex: 1 }}>
        <T kind="card" numberOfLines={1}>{title || 'New recipe'}</T>
        <T kind="small">Not saved yet. Tap to continue.</T>
      </View>
      <IconButton icon="close" label="Discard draft" color={C.soft} onPress={() => library.askDiscard()} />
    </Pressable>
  );
}

function Empty({ none, query }: { none: boolean; query: string }) {
  return (
    <View style={{ alignItems: 'center', paddingTop: 48, gap: 16 }}>
      <Plate size={140} />
      <T kind="heading">{none ? 'Nothing here yet' : 'No matches'}</T>
      <T kind="small" style={{ textAlign: 'center', maxWidth: 280 }}>
        {none ? 'Describe a dish or add some photos, and work out the recipe with Claude. You can also write one yourself.' : query ? `No recipe here mentions “${query.trim()}”.` : 'Mark a recipe from its page and it will show up here.'}
      </T>
    </View>
  );
}

function Card({ recipe }: { recipe: Recipe }) {
  const cover = coverOf(recipe);
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={recipe.title} onPress={() => router.push({ pathname: '/recipe/[id]', params: { id: recipe.id } })} style={({ pressed }) => [s.card, pressed && { opacity: 0.8 }]}>
      <View style={s.cardPhoto}>{cover ? <Photo name={cover} style={{ width: '100%', height: '100%', borderRadius: 0 }} /> : <Plate size={88} />}</View>
      <View style={{ padding: 12, gap: 2 }}>
        <T kind="card" numberOfLines={2}>{recipe.title}</T>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
          <T kind="small" numberOfLines={1} style={{ flex: 1 }}>{recipe.tags.slice(0, 2).join(', ')}</T>
          {recipe.wantToTry && <Icon name="bookmark" size={15} />}
          {recipe.favourite && <Icon name="heart" size={15} color={C.tomato} />}
        </View>
      </View>
    </Pressable>
  );
}

const s = StyleSheet.create({
  top: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingLeft: 16, paddingRight: 8, paddingTop: 8 },
  search: { flexDirection: 'row', alignItems: 'center', gap: 8, marginHorizontal: 16, marginTop: 8, paddingHorizontal: 14, height: 48, borderRadius: 14, backgroundColor: C.white, borderWidth: 1, borderColor: C.line },
  input: { flex: 1, fontSize: 17, color: C.ink, height: '100%' },
  filters: { flexDirection: 'row', gap: 8, paddingHorizontal: 16, paddingTop: 12 },
  chip: { paddingHorizontal: 14, paddingVertical: 7, borderRadius: 20, borderWidth: 1, borderColor: C.line, backgroundColor: C.white },
  unsaved: { flexDirection: 'row', alignItems: 'center', gap: 12, paddingVertical: 8, paddingLeft: 14, paddingRight: 4, borderRadius: 14, backgroundColor: C.pale, marginBottom: 4 },
  card: { flex: 1, maxWidth: '49%', borderRadius: 16, backgroundColor: C.white, borderWidth: 1, borderColor: C.line, overflow: 'hidden' },
  cardPhoto: { aspectRatio: 1.1, alignItems: 'center', justifyContent: 'center', backgroundColor: C.pale },
  add: { position: 'absolute', alignSelf: 'center', paddingHorizontal: 28, boxShadow: '0 6px 18px rgba(20,35,61,0.25)' },
});
