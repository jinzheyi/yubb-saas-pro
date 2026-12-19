import { ref, markRaw, computed, nextTick, watch } from 'vue';
import utils from '@/components/flowComponents/packages/utils';
import _ from 'lodash-es';

const HISTORY_LIMIT = 30;

const pickSnapshot = (source) => ({
  store: source.store || [],
  fields: source.fields || [],
  data: source.data || {},
  logic: source.logic || {},
  dataSources: source.dataSources || [],
  jsEnhance: source.jsEnhance || null,
});

export const useHistory = (source, onRestore) => {
  const onOff = ref(true);
  const createRecord = () => {
    return markRaw({
      snapshot: JSON.stringify(pickSnapshot(source)),
      timestamp: Date.now(),
    });
  };
  const last = ref(createRecord());
  const undoStack = ref([]);
  const redoStack = ref([]);
  const canUndo = computed(() => undoStack.value.length > 0);
  const canRedo = computed(() => redoStack.value.length > 0);

  const setSource = (state) => {
    last.value = state;
    stop();
    let snapshot = {};
    try {
      snapshot = JSON.parse(state.snapshot);
    } catch (e) {
      snapshot = {};
    }
    source.store = snapshot.store || [];
    source.fields = snapshot.fields || [];
    source.data = snapshot.data || {};
    source.logic = snapshot.logic || {};
    source.dataSources = snapshot.dataSources || [];
    if (snapshot.jsEnhance) {
      source.jsEnhance = snapshot.jsEnhance;
    }
    source.store.forEach((e) => {
      utils.addContext(e, source.store);
    });
    nextTick(() => {
      run();
      onRestore && onRestore(snapshot);
    });
  };

  const undo = () => {
    try {
      fn.flush();
    } catch (e) {
      // ignore
    }
    const state = undoStack.value.shift();
    if (state) {
      redoStack.value.unshift(last.value);
      setSource(state);
    }
  };

  const redo = () => {
    try {
      fn.flush();
    } catch (e) {
      // ignore
    }
    const state = redoStack.value.shift();
    if (state) {
      undoStack.value.unshift(last.value);
      setSource(state);
    }
  };

  const commit = () => {
    const current = JSON.stringify(pickSnapshot(source));
    if (current === last.value.snapshot) return;
    undoStack.value.unshift(last.value);
    if (undoStack.value.length > HISTORY_LIMIT) {
      undoStack.value.splice(HISTORY_LIMIT);
    }
    if (redoStack.value.length) {
      redoStack.value.splice(0, redoStack.value.length);
    }
    last.value = markRaw({
      snapshot: current,
      timestamp: Date.now(),
    });
  };

  const fn = _.debounce(commit, 400);
  watch(
    () => source.store,
    () => {
      if (onOff.value) {
        fn();
      }
    },
    {
      flush: 'post',
      deep: true,
    }
  );

  const stop = () => {
    onOff.value = false;
  };
  const run = () => {
    onOff.value = true;
  };
  const restart = () => {
    try {
      fn.cancel();
    } catch (e) {
      // ignore
    }
    run();
    last.value = createRecord();
    undoStack.value.splice(0, undoStack.value.length);
    redoStack.value.splice(0, redoStack.value.length);
  };

  return {
    canUndo,
    canRedo,
    undo,
    redo,
    undoStack,
    redoStack,
    last,
    stop,
    restart,
  };
};
