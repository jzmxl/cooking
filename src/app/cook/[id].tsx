import { useKeepAwake } from 'expo-keep-awake';
import { Redirect, router, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { scaleLine } from '../../core/scale';
import { Button, C, IconButton, Photo, T } from '../../ui/kit';
import { useLibrary } from '../../ui/library';

/** Page 0 is the ingredients; the steps follow. */
export default function Cook() {
  useKeepAwake();
  const { id, servings } = useLocalSearchParams<{ id: string; servings?: string }>();
  const recipe = useLibrary().recipes.find((r) => r.id === id);
  const [page, setPage] = useState(0);
  const insets = useSafeAreaInsets();
  if (!recipe) return <Redirect href="/" />;
  const total = recipe.steps.length;
  const step = page > 0 ? recipe.steps[page - 1] : null;
  const factor = (Number(servings) || recipe.servings) / recipe.servings;
  const close = () => router.back();
  return (
    <View style={{ flex: 1, backgroundColor: C.white, paddingTop: insets.top, paddingBottom: Math.max(insets.bottom, 16) }}>
      <View style={{ flexDirection: 'row', alignItems: 'center', paddingLeft: 20, paddingRight: 8 }}>
        <T kind="card" numberOfLines={1} style={{ flex: 1 }}>{recipe.title}</T>
        <IconButton icon="close" label="Stop cooking" onPress={close} />
      </View>
      <View style={{ flexDirection: 'row', gap: 4, paddingHorizontal: 20, paddingVertical: 8 }} accessible accessibilityLabel={page ? `Step ${page} of ${total}` : 'Ingredients'}>
        {recipe.steps.map((_, i) => <View key={i} style={{ flex: 1, height: 5, borderRadius: 3, backgroundColor: i < page ? C.cobalt : C.line }} />)}
      </View>
      <ScrollView key={page} contentContainerStyle={{ padding: 20, gap: 20 }}>
        <T kind="heading" style={{ color: C.cobalt }}>{step ? `Step ${page} of ${total}` : 'Get everything ready'}</T>
        {step?.photo && <Photo name={step.photo} style={{ aspectRatio: 1.2 }} />}
        {step
          ? !!step.text && <T style={{ fontSize: 26, lineHeight: 37 }}>{step.text}</T>
          : recipe.ingredients.map((line, i) => <T key={i} style={{ fontSize: 22, lineHeight: 30 }}>{scaleLine(line, factor)}</T>)}
      </ScrollView>
      <View style={{ flexDirection: 'row', gap: 12, paddingHorizontal: 20, paddingTop: 12 }}>
        {page > 0 && <Button label="Back" look="pale" onPress={() => setPage(page - 1)} style={{ minHeight: 60, borderRadius: 30, flex: 1 }} />}
        <Button label={page === total ? 'Finish' : page ? 'Next' : 'Start'} onPress={page === total ? close : () => setPage(page + 1)} style={{ minHeight: 60, borderRadius: 30, flex: 2 }} />
      </View>
    </View>
  );
}
