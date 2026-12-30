/**
 * Global enhancer that adds a maximize/restore button to every standard Element Plus
 * `.el-dialog` that does not already provide its own custom header / fullscreen toggle.
 */
const ENTER_FS_SVG =
  '<svg viewBox="0 0 15 15" width="15" height="15" fill="currentColor" aria-hidden="true"><path d="M2 2.5C2 2.22386 2.22386 2 2.5 2H5.5C5.77614 2 6 2.22386 6 2.5C6 2.77614 5.77614 3 5.5 3H3V5.5C3 5.77614 2.77614 6 2.5 6C2.22386 6 2 5.77614 2 5.5V2.5ZM9 2.5C9 2.22386 9.22386 2 9.5 2H12.5C12.7761 2 13 2.22386 13 2.5V5.5C13 5.77614 12.7761 6 12.5 6C12.2239 6 12 5.77614 12 5.5V3H9.5C9.22386 3 9 2.77614 9 2.5ZM2.5 9C2.77614 9 3 9.22386 3 9.5V12H5.5C5.77614 12 6 12.2239 6 12.5C6 12.7761 5.77614 13 5.5 13H2.5C2.22386 13 2 12.7761 2 12.5V9.5C2 9.22386 2.22386 9 2.5 9ZM12.5 9C12.7761 9 13 9.22386 13 9.5V12.5C13 12.7761 12.7761 13 12.5 13H9.5C9.22386 13 9 12.7761 9 12.5C9 12.2239 9.22386 12 9.5 12H12V9.5C12 9.22386 12.2239 9 12.5 9Z"/></svg>'

const EXIT_FS_SVG =
  '<svg viewBox="0 0 15 15" width="15" height="15" fill="currentColor" aria-hidden="true"><path d="M5.5 2C5.77614 2 6 2.22386 6 2.5V5.5C6 5.77614 5.77614 6 5.5 6H2.5C2.22386 6 2 5.77614 2 5.5C2 5.22386 2.22386 5 2.5 5H5V2.5C5 2.22386 5.22386 2 5.5 2ZM9.5 2C9.77614 2 10 2.22386 10 2.5V5H12.5C12.7761 5 13 5.22386 13 5.5C13 5.77614 12.7761 6 12.5 6H9.5C9.22386 6 9 5.77614 9 5.5V2.5C9 2.22386 9.22386 2 9.5 2ZM2 9.5C2 9.22386 2.22386 9 2.5 9H5.5C5.77614 9 6 9.22386 6 9.5V12.5C6 12.7761 5.77614 13 5.5 13C5.22386 13 5 12.7761 5 12.5V10H2.5C2.22386 10 2 9.77614 2 9.5ZM9.5 9H12.5C12.7761 9 13 9.22386 13 9.5C13 9.77614 12.7761 10 12.5 10H10V12.5C10 12.7761 9.77614 13 9.5 13C9.22386 13 9 12.7761 9 12.5V9.5C9 9.22386 9.22386 9 9.5 9Z"/></svg>'

function enhanceDialog(dialog: HTMLElement) {
  if (dialog.dataset.fsEnhanced === 'true') return
  const header = dialog.querySelector<HTMLElement>(':scope > .el-dialog__header')
  if (!header) return

  // Skip dialogs that already render their own fullscreen/close header controls
  if (
    header.querySelector('.el-dialog__fullscreen-btn') ||
    header.querySelector('[title*="全屏"], [title*="放大"], [title*="复原"]')
  ) {
    dialog.dataset.fsEnhanced = 'true'
    return
  }

  const closeBtn = header.querySelector<HTMLElement>(':scope > .el-dialog__headerbtn')
  if (!closeBtn) return

  dialog.dataset.fsEnhanced = 'true'

  const fsBtn = document.createElement('button')
  fsBtn.type = 'button'
  fsBtn.className = 'el-dialog__headerbtn el-dialog__fullscreen-btn'
  fsBtn.setAttribute('aria-label', '放大或复原')
  fsBtn.title = '放大'
  fsBtn.style.setProperty('display', 'inline-flex', 'important')
  fsBtn.style.setProperty('align-items', 'center', 'important')
  fsBtn.style.setProperty('justify-content', 'center', 'important')
  fsBtn.innerHTML = ENTER_FS_SVG

  header.insertBefore(fsBtn, closeBtn)

  // Position right next to closeBtn regardless of whether theme uses absolute or flex header layout
  requestAnimationFrame(() => {
    const closeStyle = window.getComputedStyle(closeBtn)
    if (closeStyle.position === 'absolute' || closeStyle.position === 'fixed') {
      const closeRight = parseFloat(closeStyle.right) || 16
      const closeWidth = closeBtn.offsetWidth || 32
      fsBtn.style.setProperty('position', closeStyle.position, 'important')
      fsBtn.style.setProperty('top', closeStyle.top, 'important')
      fsBtn.style.setProperty('right', `${closeRight + closeWidth + 4}px`, 'important')
    } else {
      fsBtn.style.setProperty('position', 'static', 'important')
      fsBtn.style.setProperty('margin-left', 'auto', 'important')
      fsBtn.style.setProperty('margin-right', '4px', 'important')
    }
  })

  const origWidth = dialog.style.width
  const origMaxWidth = dialog.style.maxWidth
  const origMargin = dialog.style.margin

  const syncIcon = () => {
    const isFs = dialog.classList.contains('is-fullscreen')
    const body = dialog.querySelector<HTMLElement>(':scope > .el-dialog__body')
    fsBtn.innerHTML = isFs ? EXIT_FS_SVG : ENTER_FS_SVG
    fsBtn.title = isFs ? '复原' : '放大'
    if (isFs) {
      dialog.style.setProperty('width', '100vw', 'important')
      dialog.style.setProperty('max-width', '100vw', 'important')
      dialog.style.setProperty('height', '100vh', 'important')
      dialog.style.setProperty('max-height', '100vh', 'important')
      dialog.style.setProperty('margin', '0', 'important')
      dialog.style.setProperty('display', 'flex', 'important')
      dialog.style.setProperty('flex-direction', 'column', 'important')
      dialog.style.setProperty('overflow', 'hidden', 'important')
      if (body) {
        body.style.setProperty('flex', '1 1 auto', 'important')
        body.style.setProperty('min-height', '0', 'important')
        body.style.setProperty('overflow-y', 'auto', 'important')
      }
    } else {
      dialog.style.width = origWidth
      dialog.style.maxWidth = origMaxWidth
      dialog.style.removeProperty('height')
      dialog.style.removeProperty('max-height')
      dialog.style.margin = origMargin
      dialog.style.removeProperty('display')
      dialog.style.removeProperty('flex-direction')
      dialog.style.removeProperty('overflow')
      if (body) {
        body.style.removeProperty('flex')
        body.style.removeProperty('min-height')
        body.style.removeProperty('overflow-y')
      }
    }
  }

  fsBtn.addEventListener('click', (e) => {
    e.stopPropagation()
    dialog.classList.toggle('is-fullscreen')
    syncIcon()
  })

  // Reset fullscreen state when closing so reopening starts at default size
  closeBtn.addEventListener('click', () => {
    if (dialog.classList.contains('is-fullscreen')) {
      dialog.classList.remove('is-fullscreen')
      syncIcon()
    }
  })
}

export function setupDialogFullscreen() {
  if (typeof window === 'undefined' || typeof MutationObserver === 'undefined') return

  const scan = (root: ParentNode) => {
    if (root instanceof HTMLElement && root.classList.contains('el-dialog')) {
      enhanceDialog(root)
    }
    root.querySelectorAll?.('.el-dialog').forEach((el) => {
      if (el instanceof HTMLElement) enhanceDialog(el)
    })
  }

  scan(document.body)

  const observer = new MutationObserver((mutations) => {
    for (const m of mutations) {
      m.addedNodes.forEach((node) => {
        if (!(node instanceof HTMLElement)) return
        // O(1) 过滤：仅处理 el-dialog / el-overlay 或直接包含 el-dialog 的容器，避免全树扫描卡顿
        if (node.classList.contains('el-dialog')) {
          enhanceDialog(node)
        } else if (
          node.classList.contains('el-overlay') ||
          node.classList.contains('el-overlay-dialog') ||
          node.querySelector(':scope > .el-dialog, :scope > .el-overlay-dialog > .el-dialog')
        ) {
          scan(node)
        }
      })
    }
  })

  observer.observe(document.body, { childList: true, subtree: true })
}
