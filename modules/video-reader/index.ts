import { requireNativeModule } from 'expo';
import { Transcript } from '../../src/core/video';

export default requireNativeModule<{
  duration(uri: string): Promise<number>;
  /** Writes one JPEG per time to temporary files and returns their addresses. */
  stills(uri: string, times: number[], maxSide: number): Promise<string[]>;
  transcribe(uri: string): Promise<Transcript>;
}>('VideoReader');
