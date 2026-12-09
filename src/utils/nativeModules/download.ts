import { NativeModules } from 'react-native'

const { LXMusicDownloadManager } = NativeModules

export interface DownloadResult {
  path: string
  fileName: string
}

/**
 * 下载歌曲到 App Documents/LXMusicDownloads
 * （配合 Info.plist 的 UIFileSharingEnabled，iOS「文件」App 可见）
 * @param url  播放直链
 * @param name 文件名（一般传歌名）
 */
export const saveSong = (url: string, name: string): Promise<DownloadResult> =>
  LXMusicDownloadManager.saveSong(url, name)

/** 下载目录（原生模块 constants） */
export const getDownloadDir = (): string =>
  LXMusicDownloadManager.getConstants ? LXMusicDownloadManager.getConstants().downloadDir : ''