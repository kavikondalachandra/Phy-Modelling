/**
 * app.js - Physics Modelling Lab Reactive Client
 * Concept & Design by K.S.Chandra 2026
 */

(function () {
  'use strict';

  // State
  const state = {
    modelsByCategory: {},
    allModels: [],
    currentCategory: 'All',
    currentModelName: 'Projectile Motion',
    currentModelInfo: null,
    currentParams: {},
    currentView: '2d',
    currentPlotType: '',
    simData: null,
    isDarkMode: true,
    // Animation state
    animPlaying: false,
    animFrame: 0,
    animTimer: null,
    animSpeed: 1.0,
  };

  // DOM Elements
  const el = {
    categoryPills: document.getElementById('categoryPills'),
    modelSelect: document.getElementById('modelSelect'),
    presetSelect: document.getElementById('presetSelect'),
    presetContainer: document.getElementById('presetContainer'),
    parametersList: document.getElementById('parametersList'),
    runBtn: document.getElementById('runBtn'),
    resetBtn: document.getElementById('resetBtn'),
    exportJsonBtn: document.getElementById('exportJsonBtn'),
    exportCsvBtn: document.getElementById('exportCsvBtn'),
    statusText: document.getElementById('statusText'),
    themeLight: document.getElementById('themeLight'),
    themeDark: document.getElementById('themeDark'),
    openAboutBtn: document.getElementById('openAboutBtn'),
    closeAboutBtn: document.getElementById('closeAboutBtn'),
    closeAboutBtn2: document.getElementById('closeAboutBtn2'),
    aboutModal: document.getElementById('aboutModal'),
    viewTabs: document.getElementById('viewTabs'),
    plotTypeSelect: document.getElementById('plotTypeSelect'),
    plotViewSelectorWrapper: document.getElementById('plotViewSelectorWrapper'),
    cameraPresetWrapper: document.getElementById('cameraPresetWrapper'),
    // Animation Elements
    animationPanel: document.getElementById('animationPanel'),
    animScrubber: document.getElementById('animScrubber'),
    animTimeDisplay: document.getElementById('animTimeDisplay'),
    animPlayBtn: document.getElementById('animPlayBtn'),
    animPlayIcon: document.getElementById('animPlayIcon'),
    animPrevBtn: document.getElementById('animPrevBtn'),
    animNextBtn: document.getElementById('animNextBtn'),
    // View Containers
    view2DContainer: document.getElementById('view2DContainer'),
    view3DContainer: document.getElementById('view3DContainer'),
    viewSplitContainer: document.getElementById('viewSplitContainer'),
    viewTheoryContainer: document.getElementById('viewTheoryContainer'),
    viewDiagnosticsContainer: document.getElementById('viewDiagnosticsContainer'),
    // Plots
    plot2d: document.getElementById('plot2d'),
    plot3d: document.getElementById('plot3d'),
    plotSplit2d: document.getElementById('plotSplit2d'),
    plotSplit3d: document.getElementById('plotSplit3d'),
    // Theory & Diagnostics
    theoryTitle: document.getElementById('theoryTitle'),
    theoryFormula: document.getElementById('theoryFormula'),
    theoryDescription: document.getElementById('theoryDescription'),
    metricsList: document.getElementById('metricsList'),
    diagnosticLog: document.getElementById('diagnosticLog'),
  };

  // --------------------------------------------------------------------------
  // Initialization
  // --------------------------------------------------------------------------
  async function init() {
    setupTheme();
    setupEventListeners();
    await fetchCategories();
    await selectModel(state.currentModelName);
  }

  function setupTheme() {
    const saved = localStorage.getItem('phy_theme');
    if (saved === 'light') {
      setLightMode();
    } else {
      setDarkMode();
    }
  }

  function setDarkMode() {
    state.isDarkMode = true;
    document.documentElement.classList.add('dark');
    el.themeDark.classList.add('bg-white', 'dark:bg-cyan-500/20', 'text-cyan-600', 'dark:text-cyan-300', 'shadow-sm');
    el.themeLight.classList.remove('bg-white', 'dark:bg-cyan-500/20', 'text-cyan-600', 'dark:text-cyan-300', 'shadow-sm');
    localStorage.setItem('phy_theme', 'dark');
    if (state.simData) renderCurrentView();
  }

  function setLightMode() {
    state.isDarkMode = false;
    document.documentElement.classList.remove('dark');
    el.themeLight.classList.add('bg-white', 'text-cyan-600', 'shadow-sm');
    el.themeDark.classList.remove('bg-white', 'dark:bg-cyan-500/20', 'text-cyan-600', 'dark:text-cyan-300', 'shadow-sm');
    localStorage.setItem('phy_theme', 'light');
    if (state.simData) renderCurrentView();
  }

  // --------------------------------------------------------------------------
  // API Calls
  // --------------------------------------------------------------------------
  async function fetchCategories() {
    try {
      const res = await fetch('/api/categories');
      const data = await res.json();
      state.modelsByCategory = data.models_by_category;
      state.allModels = data.all_models;
      populateModelDropdown();
    } catch (err) {
      console.error('Error fetching categories:', err);
    }
  }

  function populateModelDropdown() {
    const models = (state.currentCategory === 'All')
      ? state.allModels
      : (state.modelsByCategory[state.currentCategory] || []);

    el.modelSelect.innerHTML = '';
    models.forEach(m => {
      const opt = document.createElement('option');
      opt.value = m.name;
      opt.textContent = m.name;
      if (m.name === state.currentModelName) opt.selected = true;
      el.modelSelect.appendChild(opt);
    });

    if (models.length > 0 && !models.some(m => m.name === state.currentModelName)) {
      state.currentModelName = models[0].name;
      el.modelSelect.value = state.currentModelName;
    }
  }

  async function selectModel(modelName) {
    state.currentModelName = modelName;
    stopAnimation();

    try {
      const res = await fetch(`/api/model/${encodeURIComponent(modelName)}`);
      const info = await res.json();
      state.currentModelInfo = info;

      // Populate Presets
      el.presetSelect.innerHTML = '<option value="">-- Choose a Preset --</option>';
      if (info.presets && Object.keys(info.presets).length > 0) {
        el.presetContainer.classList.remove('hidden');
        for (const presetName of Object.keys(info.presets)) {
          const opt = document.createElement('option');
          opt.value = presetName;
          opt.textContent = presetName;
          el.presetSelect.appendChild(opt);
        }
      } else {
        el.presetContainer.classList.add('hidden');
      }

      // Populate Plot Types
      el.plotTypeSelect.innerHTML = '';
      info.plot_types.forEach(pt => {
        const opt = document.createElement('option');
        opt.value = pt;
        opt.textContent = pt;
        el.plotTypeSelect.appendChild(opt);
      });
      state.currentPlotType = info.plot_types[0] || 'Default';

      // Render Parameters list and collect defaults
      state.currentParams = {};
      renderParameters(info.parameters);

      // Render Theory formulation
      renderTheory(info.theory);

      // Auto-compute simulation
      await runSimulation();
    } catch (err) {
      console.error('Error loading model info:', err);
    }
  }

  // --------------------------------------------------------------------------
  // Parameter UI Generation
  // --------------------------------------------------------------------------
  function renderParameters(parameters) {
    el.parametersList.innerHTML = '';

    parameters.forEach(p => {
      state.currentParams[p.name] = p.default;

      const item = document.createElement('div');
      item.className = 'param-item bg-slate-50 dark:bg-cosmic-850 p-2.5 rounded-lg border border-slate-200 dark:border-cosmic-800';

      const header = document.createElement('div');
      header.className = 'flex items-center justify-between mb-1 text-xs';
      header.innerHTML = `
        <span class="font-medium text-slate-700 dark:text-slate-300" title="${p.description}">${p.label}</span>
        <span class="text-[11px] font-mono text-cyan-600 dark:text-cyan-400 font-semibold" id="val_${p.name}">${p.default} ${p.unit || ''}</span>
      `;
      item.appendChild(header);

      if (p.param_type === 'select') {
        const select = document.createElement('select');
        select.className = 'w-full bg-white dark:bg-cosmic-900 border border-slate-300 dark:border-cosmic-700 text-slate-800 dark:text-slate-200 text-xs rounded px-2 py-1.5 focus:ring-1 focus:ring-cyan-500';
        p.options.forEach(optVal => {
          const opt = document.createElement('option');
          opt.value = optVal;
          opt.textContent = optVal;
          if (optVal === p.default) opt.selected = true;
          select.appendChild(opt);
        });
        select.addEventListener('change', () => {
          state.currentParams[p.name] = select.value;
          document.getElementById(`val_${p.name}`).textContent = `${select.value}`;
          debouncedRunSimulation();
        });
        item.appendChild(select);
      } else {
        // Slider + Number input row
        const controlsRow = document.createElement('div');
        controlsRow.className = 'flex items-center gap-2';

        const slider = document.createElement('input');
        slider.type = 'range';
        slider.min = p.min !== null ? p.min : 0;
        slider.max = p.max !== null ? p.max : (p.default * 2 || 100);
        slider.step = p.step || 'any';
        slider.value = p.default;
        slider.className = 'flex-1 cursor-pointer';

        const numInput = document.createElement('input');
        numInput.type = 'number';
        numInput.min = p.min !== null ? p.min : '';
        numInput.max = p.max !== null ? p.max : '';
        numInput.step = p.step || 'any';
        numInput.value = p.default;
        numInput.className = 'w-16 bg-white dark:bg-cosmic-900 border border-slate-300 dark:border-cosmic-700 text-slate-800 dark:text-slate-200 text-xs rounded px-1.5 py-1 text-right font-mono';

        const updateVal = (val) => {
          const num = (p.param_type === 'integer') ? parseInt(val, 10) : parseFloat(val);
          state.currentParams[p.name] = num;
          slider.value = num;
          numInput.value = num;
          document.getElementById(`val_${p.name}`).textContent = `${num} ${p.unit || ''}`;
          debouncedRunSimulation();
        };

        slider.addEventListener('input', (e) => updateVal(e.target.value));
        numInput.addEventListener('change', (e) => updateVal(e.target.value));

        controlsRow.appendChild(slider);
        controlsRow.appendChild(numInput);
        item.appendChild(controlsRow);
      }

      el.parametersList.appendChild(item);
    });
  }

  // Debounced runner for smooth slider changes
  let debounceTimeout = null;
  function debouncedRunSimulation() {
    clearTimeout(debounceTimeout);
    debounceTimeout = setTimeout(() => {
      runSimulation();
    }, 40);
  }

  // --------------------------------------------------------------------------
  // Simulation Execution
  // --------------------------------------------------------------------------
  async function runSimulation() {
    el.statusText.textContent = 'Simulating...';
    try {
      const res = await fetch('/api/simulate', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model_name: state.currentModelName,
          parameters: state.currentParams,
          plot_type: state.currentPlotType,
          dark_mode: state.isDarkMode,
        }),
      });

      const data = await res.json();
      if (data.error) {
        el.statusText.textContent = 'Simulation Error';
        alert(`Error: ${data.error}`);
        return;
      }

      state.simData = data;
      el.statusText.textContent = `Ready: ${state.currentModelName}`;

      // Animation setup
      if (data.has_animation && data.animation_frames && data.animation_frames.length > 0) {
        el.animationPanel.classList.remove('hidden');
        el.animScrubber.max = data.animation_frames.length - 1;
        el.animScrubber.value = 0;
        state.animFrame = 0;
        updateAnimTimeDisplay();
      } else {
        el.animationPanel.classList.add('hidden');
        stopAnimation();
      }

      // Render Visualizations
      renderCurrentView();

      // Render Diagnostics
      renderDiagnostics(data.metadata, data.results_text);
    } catch (err) {
      console.error('Simulation call failed:', err);
      el.statusText.textContent = 'Error';
    }
  }

  // --------------------------------------------------------------------------
  // Rendering Views
  // --------------------------------------------------------------------------
  function renderCurrentView() {
    if (!state.simData) return;

    // Hide all view panels
    el.view2DContainer.classList.add('hidden');
    el.view3DContainer.classList.add('hidden');
    el.viewSplitContainer.classList.add('hidden');
    el.viewTheoryContainer.classList.add('hidden');
    el.viewDiagnosticsContainer.classList.add('hidden');

    // Show appropriate view
    if (state.currentView === '2d') {
      el.view2DContainer.classList.remove('hidden');
      el.plotViewSelectorWrapper.classList.remove('hidden');
      el.cameraPresetWrapper.classList.add('hidden');
      renderPlot('plot2d', state.simData.traces, state.simData.layout);
    } else if (state.currentView === '3d') {
      el.view3DContainer.classList.remove('hidden');
      el.plotViewSelectorWrapper.classList.add('hidden');
      el.cameraPresetWrapper.classList.remove('hidden');
      renderPlot('plot3d', state.simData.traces_3d, state.simData.layout_3d);
    } else if (state.currentView === 'split') {
      el.viewSplitContainer.classList.remove('hidden');
      el.plotViewSelectorWrapper.classList.remove('hidden');
      el.cameraPresetWrapper.classList.remove('hidden');
      renderPlot('plotSplit2d', state.simData.traces, state.simData.layout);
      renderPlot('plotSplit3d', state.simData.traces_3d, state.simData.layout_3d);
    } else if (state.currentView === 'theory') {
      el.viewTheoryContainer.classList.remove('hidden');
      el.plotViewSelectorWrapper.classList.add('hidden');
      el.cameraPresetWrapper.classList.add('hidden');
    } else if (state.currentView === 'diagnostics') {
      el.viewDiagnosticsContainer.classList.remove('hidden');
      el.plotViewSelectorWrapper.classList.add('hidden');
      el.cameraPresetWrapper.classList.add('hidden');
    }
  }

  function renderPlot(targetId, traces, layout) {
    const config = {
      responsive: true,
      displayModeBar: true,
      displaylogo: false,
      modeBarButtonsToRemove: ['sendDataToCloud'],
    };

    Plotly.react(targetId, traces, layout, config);
  }

  function applyCameraPreset(preset) {
    let eye = { x: 1.5, y: 1.5, z: 1.2 };
    if (preset === 'top') {
      eye = { x: 0.0, y: 0.0, z: 2.2 };
    } else if (preset === 'front') {
      eye = { x: 0.0, y: 2.2, z: 0.0 };
    } else if (preset === 'side') {
      eye = { x: 2.2, y: 0.0, z: 0.0 };
    }

    const update = { 'scene.camera.eye': eye };
    if (state.currentView === '3d') {
      Plotly.relayout('plot3d', update);
    } else if (state.currentView === 'split') {
      Plotly.relayout('plotSplit3d', update);
    }
  }

  // --------------------------------------------------------------------------
  // Animation Player
  // --------------------------------------------------------------------------
  function toggleAnimation() {
    if (state.animPlaying) {
      stopAnimation();
    } else {
      startAnimation();
    }
  }

  function startAnimation() {
    if (!state.simData || !state.simData.animation_frames || state.simData.animation_frames.length === 0) return;
    state.animPlaying = true;
    el.animPlayIcon.textContent = 'pause';

    const intervalMs = Math.max(30, Math.round(100 / state.animSpeed));
    clearInterval(state.animTimer);
    state.animTimer = setInterval(() => {
      state.animFrame++;
      if (state.animFrame >= state.simData.animation_frames.length) {
        state.animFrame = 0;
      }
      el.animScrubber.value = state.animFrame;
      renderAnimationFrame(state.animFrame);
    }, intervalMs);
  }

  function stopAnimation() {
    state.animPlaying = false;
    el.animPlayIcon.textContent = 'play_arrow';
    clearInterval(state.animTimer);
  }

  function renderAnimationFrame(idx) {
    if (!state.simData || !state.simData.animation_frames) return;
    const frame = state.simData.animation_frames[idx];
    if (!frame) return;

    updateAnimTimeDisplay(frame.time);

    // If 2D plot active, update traces
    if (state.currentView === '2d' && frame.traces) {
      Plotly.react('plot2d', frame.traces, state.simData.layout);
    } else if (state.currentView === '3d' && frame.traces) {
      Plotly.react('plot3d', frame.traces, state.simData.layout_3d);
    } else if (state.currentView === 'split' && frame.traces) {
      Plotly.react('plotSplit2d', frame.traces, state.simData.layout);
    }
  }

  function updateAnimTimeDisplay(timeVal) {
    if (timeVal !== undefined) {
      el.animTimeDisplay.textContent = `t = ${timeVal} s`;
    } else if (state.simData && state.simData.animation_frames && state.simData.animation_frames[state.animFrame]) {
      el.animTimeDisplay.textContent = `t = ${state.simData.animation_frames[state.animFrame].time} s`;
    }
  }

  // --------------------------------------------------------------------------
  // Theory & Diagnostics Renderers
  // --------------------------------------------------------------------------
  function renderTheory(theory) {
    if (!theory) return;
    el.theoryTitle.textContent = theory.title || 'Mathematical Physics Model';
    el.theoryDescription.textContent = theory.description || '';

    if (window.katex && theory.equation) {
      try {
        katex.render(theory.equation, el.theoryFormula, {
          displayMode: true,
          throwOnError: false,
        });
      } catch (e) {
        el.theoryFormula.textContent = theory.equation;
      }
    } else {
      el.theoryFormula.textContent = theory.equation || '';
    }
  }

  function renderDiagnostics(metadata, logText) {
    el.metricsList.innerHTML = '';
    if (metadata && metadata.length > 0) {
      metadata.forEach(m => {
        const row = document.createElement('div');
        row.className = 'flex items-center justify-between p-2 rounded-lg bg-slate-50 dark:bg-cosmic-850 border border-slate-200 dark:border-cosmic-800 text-xs';
        row.innerHTML = `
          <span class="text-slate-600 dark:text-slate-400 font-medium">${m.label}</span>
          <span class="font-mono font-bold text-cyan-600 dark:text-cyan-300">${m.value}</span>
        `;
        el.metricsList.appendChild(row);
      });
    }

    el.diagnosticLog.textContent = logText || 'No diagnostic output generated.';
  }

  // --------------------------------------------------------------------------
  // Export Handlers
  // --------------------------------------------------------------------------
  async function triggerExport(format) {
    try {
      const res = await fetch('/api/export', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model_name: state.currentModelName,
          parameters: state.currentParams,
          format: format,
        }),
      });

      const blob = await res.blob();
      const url = window.URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `physics_${state.currentModelName.toLowerCase().replace(/\\s+/g, '_')}_${Date.now()}.${format}`;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      window.URL.revokeObjectURL(url);
    } catch (err) {
      console.error('Export failed:', err);
    }
  }

  // --------------------------------------------------------------------------
  // Event Listeners
  // --------------------------------------------------------------------------
  function setupEventListeners() {
    // Theme triggers
    el.themeLight.addEventListener('click', setLightMode);
    el.themeDark.addEventListener('click', setDarkMode);

    // About modal
    el.openAboutBtn.addEventListener('click', () => el.aboutModal.classList.remove('hidden'));
    el.closeAboutBtn.addEventListener('click', () => el.aboutModal.classList.add('hidden'));
    el.closeAboutBtn2.addEventListener('click', () => el.aboutModal.classList.add('hidden'));

    // Category Pills
    el.categoryPills.addEventListener('click', (e) => {
      const pill = e.target.closest('.cat-pill');
      if (!pill) return;
      document.querySelectorAll('.cat-pill').forEach(p => p.classList.remove('active'));
      pill.classList.add('active');
      state.currentCategory = pill.dataset.cat;
      populateModelDropdown();
      selectModel(el.modelSelect.value);
    });

    // Model Dropdown
    el.modelSelect.addEventListener('change', () => {
      selectModel(el.modelSelect.value);
    });

    // Preset Dropdown
    el.presetSelect.addEventListener('change', () => {
      const presetKey = el.presetSelect.value;
      if (!presetKey || !state.currentModelInfo.presets[presetKey]) return;
      const presetParams = state.currentModelInfo.presets[presetKey];
      for (const [k, v] of Object.entries(presetParams)) {
        state.currentParams[k] = v;
        const valSpan = document.getElementById(`val_${k}`);
        if (valSpan) valSpan.textContent = `${v}`;
      }
      // Re-render parameters UI with new preset values
      renderParameters(state.currentModelInfo.parameters);
      // Run immediately
      runSimulation();
    });

    // Run & Reset Buttons
    el.runBtn.addEventListener('click', () => runSimulation());
    el.resetBtn.addEventListener('click', () => {
      if (state.currentModelInfo) {
        state.currentParams = {};
        renderParameters(state.currentModelInfo.parameters);
        runSimulation();
      }
    });

    // Exports
    el.exportJsonBtn.addEventListener('click', () => triggerExport('json'));
    el.exportCsvBtn.addEventListener('click', () => triggerExport('csv'));

    // View Navigation Tabs
    el.viewTabs.addEventListener('click', (e) => {
      const tab = e.target.closest('.view-tab');
      if (!tab) return;
      document.querySelectorAll('.view-tab').forEach(t => {
        t.classList.remove('active', 'bg-white', 'dark:bg-cyan-500/20', 'text-cyan-600', 'dark:text-cyan-300', 'shadow-xs');
        t.classList.add('text-slate-600', 'dark:text-slate-400');
      });
      tab.classList.add('active', 'bg-white', 'dark:bg-cyan-500/20', 'text-cyan-600', 'dark:text-cyan-300', 'shadow-xs');
      tab.classList.remove('text-slate-600', 'dark:text-slate-400');

      state.currentView = tab.dataset.view;
      renderCurrentView();
    });

    // Plot Type Dropdown (for 2D)
    el.plotTypeSelect.addEventListener('change', () => {
      state.currentPlotType = el.plotTypeSelect.value;
      if (state.simData && state.simData.all_traces_2d) {
        state.simData.traces = state.simData.all_traces_2d[state.currentPlotType] || [];
        state.simData.layout.title.text = `${state.currentModelName} — ${state.currentPlotType}`;
        renderCurrentView();
      }
    });

    // Camera Preset Buttons
    document.querySelectorAll('.cam-preset-btn').forEach(btn => {
      btn.addEventListener('click', () => applyCameraPreset(btn.dataset.preset));
    });

    // Animation Controls
    el.animPlayBtn.addEventListener('click', toggleAnimation);
    el.animPrevBtn.addEventListener('click', () => {
      stopAnimation();
      if (state.animFrame > 0) {
        state.animFrame--;
        el.animScrubber.value = state.animFrame;
        renderAnimationFrame(state.animFrame);
      }
    });
    el.animNextBtn.addEventListener('click', () => {
      stopAnimation();
      if (state.simData && state.simData.animation_frames && state.animFrame < state.simData.animation_frames.length - 1) {
        state.animFrame++;
        el.animScrubber.value = state.animFrame;
        renderAnimationFrame(state.animFrame);
      }
    });
    el.animScrubber.addEventListener('input', (e) => {
      stopAnimation();
      state.animFrame = parseInt(e.target.value, 10);
      renderAnimationFrame(state.animFrame);
    });

    // Speed Multipliers
    document.querySelectorAll('.anim-speed-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        document.querySelectorAll('.anim-speed-btn').forEach(b => {
          b.classList.remove('active', 'bg-cyan-500', 'text-white');
        });
        btn.classList.add('active', 'bg-cyan-500', 'text-white');
        state.animSpeed = parseFloat(btn.dataset.speed);
        if (state.animPlaying) {
          startAnimation(); // restart with new speed
        }
      });
    });

    // Window Resize Handling
    window.addEventListener('resize', () => {
      Plotly.Plots.resize('plot2d');
      Plotly.Plots.resize('plot3d');
      Plotly.Plots.resize('plotSplit2d');
      Plotly.Plots.resize('plotSplit3d');
    });
  }

  // Run on page load
  document.addEventListener('DOMContentLoaded', init);
})();
