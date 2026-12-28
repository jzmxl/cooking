import { useEffect, useState } from 'react';
import { Linking, ScrollView, StyleSheet, TextInput, View } from 'react-native';
import { platform } from '../platform';
import { Button, C, choose, messageOf, T, tell } from '../ui/kit';
import { library, useLibrary } from '../ui/library';

const n = (count: number, word: string) => `${count} ${word}${count === 1 ? '' : 's'}`;

export default function Settings() {
  const { recipes } = useLibrary();
  const [hasKey, setHasKey] = useState<boolean | null>(null);
  const [key, setKey] = useState('');
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    platform.key.get().then((k) => setHasKey(!!k), () => setHasKey(false));
  }, []);

  const attempt = (failure: string, work: () => Promise<void>) => async () => {
    setBusy(true);
    try {
      await work();
    } catch (e) {
      tell(failure, messageOf(e));
    } finally {
      setBusy(false);
    }
  };
  const storeKey = (value: string | null) =>
    attempt("Couldn't change the key", async () => {
      await platform.key.set(value);
      setHasKey(!!value);
      setKey('');
    });
  const exportAll = attempt("Couldn't make the backup", async () => {
    const { missingPhotos } = await library.share();
    if (missingPhotos) tell('Backup made', `${n(missingPhotos, 'photo')} couldn't be found and ${missingPhotos === 1 ? "isn't" : "aren't"} in it.`);
  });
  const restore = attempt("Couldn't restore", async () => {
    const out = await library.restore();
    if (out) tell('Restored', [`${n(out.added, 'recipe')} added.`, out.copies && `${n(out.copies, 'recipe')} differed from yours, so the backup's version was added as a copy.`, out.skipped && `${out.skipped} already here.`].filter(Boolean).join(' '));
  });

  return (
    <ScrollView keyboardShouldPersistTaps="handled" contentContainerStyle={{ padding: 16, gap: 16 }}>
      <View style={s.panel}>
        <T kind="heading">Claude</T>
        {hasKey ? (
          <>
            <T kind="small">Your API key is stored in this iPhone's Keychain. It's sent only to Anthropic, and isn't in backups.</T>
            <Button label="Remove key" look="danger" disabled={busy} onPress={() => choose('Remove the key?', 'You can add it again at any time.', [{ label: 'Remove', danger: true, run: storeKey(null) }])} />
          </>
        ) : (
          <>
            <T kind="small">To design recipes with Claude, paste an Anthropic API key. It's separate from a Claude subscription, and you pay for what you use. Everything else works without one.</T>
            <TextInput value={key} onChangeText={setKey} placeholder="sk-ant-…" placeholderTextColor={C.soft} accessibilityLabel="API key" secureTextEntry autoCapitalize="none" autoCorrect={false} style={s.input} />
            <Button label="Save key" disabled={!key.trim() || busy} onPress={storeKey(key.trim())} />
            <Button label="Get a key" look="pale" icon="open-outline" onPress={() => void Linking.openURL('https://platform.claude.com/settings/keys')} />
          </>
        )}
      </View>
      <View style={s.panel}>
        <T kind="heading">Backup</T>
        <T kind="small">Your recipes live only on this phone. Save a backup somewhere else, such as iCloud Drive, now and then. Restoring adds recipes and never replaces the ones you have.</T>
        <Button label={`Back up ${n(recipes.length, 'recipe')}`} icon="share-outline" disabled={busy || !recipes.length} onPress={exportAll} />
        <Button label="Restore from a backup" look="pale" disabled={busy} onPress={restore} />
      </View>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  panel: { backgroundColor: C.white, borderRadius: 16, borderWidth: 1, borderColor: C.line, padding: 16, gap: 12 },
  input: { borderWidth: 1, borderColor: C.line, borderRadius: 14, paddingHorizontal: 14, height: 50, fontSize: 17, color: C.ink },
});
