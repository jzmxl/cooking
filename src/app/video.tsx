import { Redirect, router } from 'expo-router';
import { useEffect, useRef, useState } from 'react';
import { ActivityIndicator, ScrollView, StyleSheet, TextInput, View } from 'react-native';
import { clock } from '../core/video';
import { platform } from '../platform';
import { Button, C, Icon, IconButton, messageOf, T, tell } from '../ui/kit';
import { library, useLibrary } from '../ui/library';

export default function FromVideo() {
  const { draft, asking, stage, error } = useLibrary();
  const [video, setVideo] = useState<{ uri: string; seconds: number } | null>(null);
  const [link, setLink] = useState('');
  const [adding, setAdding] = useState(false);
  const here = useRef(true);
  const current = useRef(video);
  current.current = video;
  useEffect(() => {
    library.clearError();
    here.current = true;
    return () => {
      here.current = false;
      // While it's still being read, the copy is needed; it's removed once the recipe is written.
      if (current.current && !library.busy()) platform.video.discard(current.current.uri);
      library.clearError();
    };
  }, []);
  if (!draft) return <Redirect href="/" />;

  const remove = () => {
    if (video) platform.video.discard(video.uri);
    setVideo(null);
  };
  const add = async () => {
    setAdding(true);
    try {
      const uri = await platform.video.pick();
      if (uri) {
        const seconds = await platform.video.seconds(uri);
        remove();
        library.clearError();
        setVideo({ uri, seconds });
      }
    } catch (e) {
      tell("Couldn't add that video", messageOf(e));
    } finally {
      setAdding(false);
    }
  };
  const go = async () => {
    if (await library.fromVideo(video?.uri ?? null, link)) {
      if (here.current) router.back();
    }
  };

  return (
    <ScrollView keyboardShouldPersistTaps="handled" automaticallyAdjustKeyboardInsets contentContainerStyle={{ padding: 16, gap: 16 }}>
      <View style={[s.panel, asking && { opacity: 0.5 }]} pointerEvents={asking ? 'none' : 'auto'}>
        <T kind="heading">Add the video</T>
        <T kind="small">In TikTok, tap Share, then Save video. If saving is turned off, record your screen while it plays. Up to 5 minutes.</T>
        {video ? (
          <View style={s.added}>
            <Icon name="videocam" />
            <T style={{ flex: 1 }}>{`Video added, ${clock(video.seconds)}`}</T>
            <IconButton icon="close" label="Remove video" color={C.soft} onPress={remove} />
          </View>
        ) : (
          <Button label={adding ? 'Adding…' : 'Choose video'} icon="videocam-outline" look="pale" disabled={adding} onPress={add} />
        )}
      </View>
      <View style={[s.panel, asking && { opacity: 0.5 }]} pointerEvents={asking ? 'none' : 'auto'}>
        <T kind="heading">Paste the link</T>
        <T kind="small">Kept on the recipe so you can watch it again. A link alone works only when the whole recipe is in the caption.</T>
        <TextInput value={link} onChangeText={setLink} placeholder="https://www.tiktok.com/…" placeholderTextColor={C.soft} accessibilityLabel="TikTok link" autoCapitalize="none" autoCorrect={false} keyboardType="url" clearButtonMode="while-editing" style={s.input} />
      </View>
      {error && (
        <View style={{ gap: 8 }}>
          <T accessibilityLiveRegion="polite" style={{ color: C.tomato }}>{error}</T>
          {error.includes('in Settings') && <Button label="Open Settings" look="pale" onPress={() => router.push('/settings')} />}
        </View>
      )}
      {asking ? (
        <View style={{ gap: 12 }}>
          <View style={{ flexDirection: 'row', gap: 10, justifyContent: 'center' }} accessibilityLiveRegion="polite">
            <ActivityIndicator color={C.cobalt} />
            <T>{stage ?? 'Starting'}…</T>
          </View>
          <Button label="Stop" look="pale" onPress={library.stop} />
        </View>
      ) : (
        <Button label="Write the recipe" disabled={adding || (!video && !link.trim())} onPress={() => void go()} />
      )}
      <T kind="small" style={{ textAlign: 'center' }}>Claude gets still pictures and the words, never the video itself.</T>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  panel: { backgroundColor: C.white, borderRadius: 16, borderWidth: 1, borderColor: C.line, padding: 16, gap: 12 },
  added: { flexDirection: 'row', alignItems: 'center', gap: 10, backgroundColor: C.pale, borderRadius: 14, paddingLeft: 14 },
  input: { borderWidth: 1, borderColor: C.line, borderRadius: 14, paddingHorizontal: 14, height: 50, fontSize: 17, color: C.ink },
});
