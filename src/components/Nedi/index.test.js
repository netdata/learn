import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { act, cleanup, render, screen } from '@testing-library/react';

import { __setMockColorMode } from '@docusaurus/theme-common';
import {
  loadNediAssets,
  reloadNediAssets,
  nediAssetsFailed,
  nediDependenciesReady,
} from './assets';
import Nedi from './index';

vi.mock('./assets', () => ({
  NEDI_ENDPOINT: 'https://nedi.netdata.cloud',
  loadNediAssets: vi.fn(),
  reloadNediAssets: vi.fn(),
  nediAssetsFailed: vi.fn(() => false),
  nediDependenciesReady: vi.fn(() => false),
}));

const PERSISTENT_ID = 'nedi-persistent';
const READY_TIMEOUT = 15000;

let embedOptions;
let setTheme;

function installEmbed() {
  window.AiAgentChatUI = function AiAgentChatUI(container, options) {
    embedOptions = options;
    container.innerHTML =
      '<div class="ai-agent-wrapper"><input class="ai-agent-input" /></div>';
    this.setTheme = setTheme;
    container.__nediInstance = this;
  };
}

// Advances past one readiness poll interval and flushes the resulting render.
const tick = (ms) => act(() => vi.advanceTimersByTime(ms));

describe('Nedi component', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    embedOptions = undefined;
    setTheme = vi.fn();
    nediDependenciesReady.mockReturnValue(false);
    nediAssetsFailed.mockReturnValue(false);
    sessionStorage.clear();
    __setMockColorMode('light');
  });

  afterEach(() => {
    // Unmount first: the component parks the embed on document.body on cleanup.
    cleanup();
    document.getElementById(PERSISTENT_ID)?.remove();
    vi.useRealTimers();
    vi.clearAllMocks();
    delete window.AiAgentChatUI;
    delete window.AiAgentChatConfig;
    delete window.posthog;
    window.history.replaceState(null, '', '/');
  });

  it('requests the assets and reports progress while they load', () => {
    render(<Nedi />);

    expect(loadNediAssets).toHaveBeenCalledTimes(1);
    expect(screen.getByRole('status')).toHaveTextContent('Loading Ask Nedi...');
  });

  it('mounts the embed as soon as the dependencies resolve', () => {
    installEmbed();
    const { container } = render(<Nedi />);

    nediDependenciesReady.mockReturnValue(true);
    tick(150);

    const mounted = container.querySelector(`#${PERSISTENT_ID}`);
    expect(mounted).not.toBeNull();
    expect(screen.queryByRole('status')).toBeNull();
    expect(window.AiAgentChatConfig).toEqual({ endpoint: 'https://nedi.netdata.cloud' });
    expect(embedOptions).toMatchObject({ mode: 'div', agentId: 'support-public', theme: 'light' });
  });

  it('mounts without polling when the dependencies are already present', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);

    const { container } = render(<Nedi />);

    expect(container.querySelector(`#${PERSISTENT_ID}`)).not.toBeNull();
  });

  it('never asks a question on its own', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);

    render(<Nedi />);

    expect(embedOptions).not.toHaveProperty('urlParams');
  });

  it('prefills a linked question and leaves sending to the visitor', () => {
    window.history.replaceState(null, '', '/docs/ask-nedi?q=why%20is%20my%20disk%20full&utm_source=docs#top');
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);

    render(<Nedi />);
    tick(150);

    const input = document.querySelector(`#${PERSISTENT_ID} .ai-agent-input`);
    expect(input.value).toBe('why is my disk full');
    expect(embedOptions).not.toHaveProperty('urlParams');
    expect(document.activeElement).toBe(input);
    expect(window.location.pathname).toBe('/docs/ask-nedi');
    expect(window.location.search).toBe('?utm_source=docs');
    expect(window.location.hash).toBe('#top');
  });

  it('accepts the question parameter as well', () => {
    window.history.replaceState(null, '', '/docs/ask-nedi?question=%20how%20do%20I%20add%20a%20parent%20');
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);

    render(<Nedi />);
    tick(150);

    const input = document.querySelector(`#${PERSISTENT_ID} .ai-agent-input`);
    expect(input.value).toBe('how do I add a parent');
    expect(window.location.search).toBe('');
  });

  it('drops its pending frames when it unmounts before they run', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    const { unmount } = render(<Nedi />);

    unmount();
    window.history.replaceState(null, '', '/docs/getting-started?q=next%20page');
    tick(150);

    const parked = document.getElementById(PERSISTENT_ID);
    expect(window.location.search).toBe('?q=next%20page');
    expect(parked.querySelector('.ai-agent-input').value).toBe('');
    expect(parked.style.minHeight).toBe('');
  });

  it('leaves the input empty when the link carries no question', () => {
    window.history.replaceState(null, '', '/docs/ask-nedi?q=%20%20&utm_source=docs');
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);

    render(<Nedi />);
    tick(150);

    expect(document.querySelector(`#${PERSISTENT_ID} .ai-agent-input`).value).toBe('');
    expect(window.location.search).toBe('?q=%20%20&utm_source=docs');
  });

  // The DOM emulator normalizes calc() when it serializes a style; compare against its own
  // serialization of the value the component writes.
  const viewportHeight = (() => {
    const probe = document.createElement('div');
    probe.style.minHeight = 'calc(100vh - 0px)';
    return probe.style.minHeight;
  })();

  it('sizes the mount and the embed to the remaining viewport', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    const { container } = render(<Nedi />);

    tick(150);

    const mount = container.firstChild;
    const mounted = document.getElementById(PERSISTENT_ID);
    expect(mount.style.minHeight).toBe(viewportHeight);
    expect(mounted.style.minHeight).toBe(viewportHeight);
    expect(mounted.querySelector('.ai-agent-wrapper').style.minHeight).toBe(viewportHeight);
    expect(document.activeElement).toBe(mounted.querySelector('.ai-agent-input'));
  });

  it('tolerates an embed that has not rendered its chat surface yet', () => {
    window.AiAgentChatUI = function AiAgentChatUI() {};
    nediDependenciesReady.mockReturnValue(true);
    render(<Nedi />);

    tick(150);

    const mounted = document.getElementById(PERSISTENT_ID);
    expect(mounted.style.minHeight).toBe(viewportHeight);
    expect(mounted.querySelector('.ai-agent-input')).toBeNull();
  });

  it('restores the scroll position recorded on the previous visit', () => {
    installEmbed();
    sessionStorage.setItem('nedi-scroll-y', '120');
    nediDependenciesReady.mockReturnValue(true);
    render(<Nedi />);

    tick(150);

    expect(window.scrollTo).toHaveBeenCalledWith(0, 120);
  });

  it('records the scroll position while the page is open', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    render(<Nedi />);
    tick(150);

    window.scrollY = 42;
    act(() => window.dispatchEvent(new Event('scroll')));

    expect(sessionStorage.getItem('nedi-scroll-y')).toBe('42');
  });

  it('parks the embed outside the page on unmount so it survives navigation', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    const { unmount } = render(<Nedi />);
    tick(150);

    unmount();

    const parked = document.getElementById(PERSISTENT_ID);
    expect(parked.parentElement).toBe(document.body);
    expect(parked.style.display).toBe('none');
  });

  it('reuses the embed instance across remounts', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    const first = render(<Nedi />);
    tick(150);
    const instance = document.getElementById(PERSISTENT_ID).__nediInstance;
    first.unmount();

    const second = render(<Nedi />);
    tick(150);

    expect(second.container.querySelector(`#${PERSISTENT_ID}`).__nediInstance).toBe(instance);
  });

  it('forwards a question to the analytics client when one is available', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    window.posthog = { capture: vi.fn() };
    render(<Nedi />);
    tick(150);

    embedOptions.onEvent({ type: 'user-message', content: 'why is my disk full' });
    embedOptions.onEvent({ type: 'other', content: 'ignored' });

    expect(window.posthog.capture).toHaveBeenCalledTimes(1);
    expect(window.posthog.capture).toHaveBeenCalledWith('nedi_question', {
      question: 'why is my disk full',
    });
  });

  it('drops a question when no analytics client is loaded', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    render(<Nedi />);
    tick(150);

    expect(() => embedOptions.onEvent({ type: 'user-message', content: 'q' })).not.toThrow();
  });

  it('follows the Docusaurus color mode', () => {
    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    const { rerender } = render(<Nedi />);
    tick(150);

    __setMockColorMode('dark');
    rerender(<Nedi />);

    expect(setTheme).toHaveBeenCalledWith('dark');
  });

  it('offers a retry when an asset fails to load', () => {
    render(<Nedi />);

    nediAssetsFailed.mockReturnValue(true);
    tick(150);

    expect(screen.getByRole('status')).toHaveTextContent('Ask Nedi could not be loaded.');
    expect(screen.getByRole('button', { name: 'Retry' })).toBeInTheDocument();
  });

  it('offers a retry when the dependencies never become usable', () => {
    render(<Nedi />);

    tick(READY_TIMEOUT);

    expect(screen.getByRole('button', { name: 'Retry' })).toBeInTheDocument();
  });

  it('re-injects the assets and resumes waiting when retried', () => {
    render(<Nedi />);
    tick(READY_TIMEOUT);

    act(() => screen.getByRole('button', { name: 'Retry' }).click());

    expect(reloadNediAssets).toHaveBeenCalledTimes(1);
    expect(screen.getByRole('status')).toHaveTextContent('Loading Ask Nedi...');

    installEmbed();
    nediDependenciesReady.mockReturnValue(true);
    tick(150);

    expect(document.getElementById(PERSISTENT_ID)).not.toBeNull();
  });

  it('offers a retry when the embed refuses to start', () => {
    window.AiAgentChatUI = function AiAgentChatUI() {
      throw new Error('embed unavailable');
    };
    nediDependenciesReady.mockReturnValue(true);

    render(<Nedi />);

    expect(screen.getByRole('button', { name: 'Retry' })).toBeInTheDocument();
  });

  it('discards the container of an embed that failed to start', () => {
    let attempts = 0;
    window.AiAgentChatUI = function AiAgentChatUI(container, options) {
      attempts += 1;
      if (attempts === 1) throw new Error('embed unavailable');
      embedOptions = options;
      container.innerHTML =
        '<div class="ai-agent-wrapper"><input class="ai-agent-input" /></div>';
      this.setTheme = setTheme;
      container.__nediInstance = this;
    };
    nediDependenciesReady.mockReturnValue(true);
    render(<Nedi />);

    expect(document.getElementById(PERSISTENT_ID)).toBeNull();

    act(() => screen.getByRole('button', { name: 'Retry' }).click());
    tick(150);

    expect(attempts).toBe(2);
    expect(document.getElementById(PERSISTENT_ID).__nediInstance).toBeDefined();
    expect(screen.queryByRole('status')).toBeNull();
  });
});
