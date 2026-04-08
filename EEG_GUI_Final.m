function EEG_GUI_Final
clc;
close all;

% Shared variables
eeg_signal = [];
filtered_signal = [];
fs = 160;
time_axis = [];
states = {};
delta_all = [];
theta_all = [];
alpha_all = [];
beta_all = [];
state_num = [];
selectedFile = '';

%% Main window
fig = uifigure('Name', 'EEG Signal Analysis GUI', ...
    'Position', [50 30 1550 860], ...
    'Color', [0.12 0.12 0.12]);

%% Title
uilabel(fig, ...
    'Text', 'EEG Signal Analysis and Brain State Detection', ...
    'Position', [470 815 650 30], ...
    'FontSize', 22, ...
    'FontWeight', 'bold', ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.12 0.12 0.12]);

%% Buttons
uibutton(fig, 'push', ...
    'Text', 'Load EDF File', ...
    'Position', [30 805 130 35], ...
    'ButtonPushedFcn', @loadEDF);

uibutton(fig, 'push', ...
    'Text', 'Analyze EEG', ...
    'Position', [180 805 130 35], ...
    'ButtonPushedFcn', @analyzeEEG);

uibutton(fig, 'push', ...
    'Text', 'Clear', ...
    'Position', [330 805 130 35], ...
    'ButtonPushedFcn', @clearGUI);

%% File label
lblFile = uilabel(fig, ...
    'Text', 'No EDF file selected', ...
    'Position', [30 770 800 25], ...
    'FontSize', 12, ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.12 0.12 0.12]);

%% Dominant state panel
uilabel(fig, ...
    'Text', 'Dominant State', ...
    'Position', [1260 795 140 25], ...
    'FontSize', 15, ...
    'FontWeight', 'bold', ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.12 0.12 0.12]);

lblState = uilabel(fig, ...
    'Text', 'NOT ANALYZED', ...
    'Position', [1210 740 240 45], ...
    'HorizontalAlignment', 'center', ...
    'FontSize', 18, ...
    'FontWeight', 'bold', ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.35 0.35 0.35]);

%% Summary
uilabel(fig, ...
    'Text', 'Summary', ...
    'Position', [1210 690 100 25], ...
    'FontSize', 15, ...
    'FontWeight', 'bold', ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.12 0.12 0.12]);

txtSummary = uitextarea(fig, ...
    'Position', [1180 500 300 180], ...
    'Editable', 'off', ...
    'FontSize', 12, ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.18 0.18 0.18], ...
    'Value', {'Summary will appear here'});

%% Table
uilabel(fig, ...
    'Text', 'Detected States Table', ...
    'Position', [1210 455 180 25], ...
    'FontSize', 15, ...
    'FontWeight', 'bold', ...
    'FontColor', [1 1 1], ...
    'BackgroundColor', [0.12 0.12 0.12]);

tblStates = uitable(fig, ...
    'Position', [1180 110 300 340], ...
    'ColumnName', {'Time (s)', 'Detected State'}, ...
    'Data', cell(0,2));

%% Axes: Original EEG
ax1 = uiaxes(fig, 'Position', [30 520 520 210], ...
    'BackgroundColor', [0.08 0.08 0.08], ...
    'XColor', [1 1 1], 'YColor', [1 1 1], ...
    'GridColor', [0.7 0.7 0.7]);
title(ax1, 'Original EEG Signal', 'Color', 'w');
xlabel(ax1, 'Samples', 'Color', 'w');
ylabel(ax1, 'Amplitude', 'Color', 'w');
grid(ax1, 'on');

%% Axes: Filtered EEG
ax2 = uiaxes(fig, 'Position', [600 520 520 210], ...
    'BackgroundColor', [0.08 0.08 0.08], ...
    'XColor', [1 1 1], 'YColor', [1 1 1], ...
    'GridColor', [0.7 0.7 0.7]);
title(ax2, 'Filtered EEG Signal', 'Color', 'w');
xlabel(ax2, 'Samples', 'Color', 'w');
ylabel(ax2, 'Amplitude', 'Color', 'w');
grid(ax2, 'on');

%% Axes: Band powers
ax3 = uiaxes(fig, 'Position', [30 260 520 210], ...
    'BackgroundColor', [0.08 0.08 0.08], ...
    'XColor', [1 1 1], 'YColor', [1 1 1], ...
    'GridColor', [0.7 0.7 0.7]);
title(ax3, 'Band Powers Over Time', 'Color', 'w');
xlabel(ax3, 'Time (s)', 'Color', 'w');
ylabel(ax3, 'Power', 'Color', 'w');
grid(ax3, 'on');

%% Axes: State plot
ax4 = uiaxes(fig, 'Position', [600 260 520 210], ...
    'BackgroundColor', [0.08 0.08 0.08], ...
    'XColor', [1 1 1], 'YColor', [1 1 1], ...
    'GridColor', [0.7 0.7 0.7]);
title(ax4, 'Detected State Over Time', 'Color', 'w');
xlabel(ax4, 'Time (s)', 'Color', 'w');
ylabel(ax4, 'State', 'Color', 'w');
grid(ax4, 'on');

%% Axes: Spectrogram inside GUI
ax5 = uiaxes(fig, 'Position', [30 20 1090 210], ...
    'BackgroundColor', [0.08 0.08 0.08], ...
    'XColor', [1 1 1], 'YColor', [1 1 1], ...
    'GridColor', [0.7 0.7 0.7]);
title(ax5, 'EEG Spectrogram', 'Color', 'w');
xlabel(ax5, 'Time (s)', 'Color', 'w');
ylabel(ax5, 'Frequency (Hz)', 'Color', 'w');

%% Load EDF
    function loadEDF(~, ~)
        [file, path] = uigetfile('*.edf', 'Select EEG EDF File');

        if isequal(file, 0)
            uialert(fig, 'No file selected.', 'File Error');
            return;
        end

        selectedFile = fullfile(path, file);
        lblFile.Text = ['Selected File: ' selectedFile];

        try
            data = edfread(selectedFile);
            eeg_signal = data{:,1};
            eeg_signal = cell2mat(eeg_signal);

            plot(ax1, eeg_signal, 'c', 'LineWidth', 1);
            title(ax1, 'Original EEG Signal', 'Color', 'w');
            xlabel(ax1, 'Samples', 'Color', 'w');
            ylabel(ax1, 'Amplitude', 'Color', 'w');
            grid(ax1, 'on');

            txtSummary.Value = {'EDF file loaded successfully'};
            lblState.Text = 'FILE LOADED';
            lblState.BackgroundColor = [0.2 0.4 0.8];

        catch ME
            uialert(fig, ['Error loading EDF file: ' ME.message], 'Load Error');
        end
    end

%% Analyze EEG
    function analyzeEEG(~, ~)
        if isempty(eeg_signal)
            uialert(fig, 'Please load an EDF file first.', 'No Data');
            return;
        end

        try
            filtered_signal = [];
            time_axis = [];
            states = {};
            delta_all = [];
            theta_all = [];
            alpha_all = [];
            beta_all = [];
            state_num = [];

            % Filter
            [b, a] = butter(4, [0.5 30] / (fs / 2), 'bandpass');
            filtered_signal = filtfilt(b, a, eeg_signal);

            % Plot filtered signal
            plot(ax2, filtered_signal, 'y', 'LineWidth', 1);
            title(ax2, 'Filtered EEG Signal', 'Color', 'w');
            xlabel(ax2, 'Samples', 'Color', 'w');
            ylabel(ax2, 'Amplitude', 'Color', 'w');
            grid(ax2, 'on');

            % Window analysis
            window_sec = 2;
            window_length = window_sec * fs;
            step = window_length;

            for i = 1:step:(length(filtered_signal) - window_length + 1)
                segment = filtered_signal(i:i + window_length - 1);

                [pxx, f] = pwelch(segment, [], [], [], fs);

                delta = bandpower(pxx, f, [0.5 4], 'psd');
                theta = bandpower(pxx, f, [4 8], 'psd');
                alpha = bandpower(pxx, f, [8 13], 'psd');
                beta  = bandpower(pxx, f, [13 30], 'psd');

                delta_all(end + 1) = delta;
                theta_all(end + 1) = theta;
                alpha_all(end + 1) = alpha;
                beta_all(end + 1)  = beta;
                time_axis(end + 1) = i / fs;

                beta_alpha = beta / (alpha + eps);
                theta_alpha = theta / (alpha + eps);
                delta_ratio = delta / (delta + theta + alpha + beta + eps);

                if beta_alpha > 1.2
                    state = 'Focused';
                    state_num(end + 1) = 4;
                elseif alpha > beta && alpha > theta
                    state = 'Relaxed';
                    state_num(end + 1) = 3;
                elseif theta_alpha > 1.1
                    state = 'Drowsy';
                    state_num(end + 1) = 2;
                elseif delta_ratio > 0.45
                    state = 'Deep Sleep';
                    state_num(end + 1) = 1;
                else
                    state = 'Normal';
                    state_num(end + 1) = 3;
                end

                states{end + 1} = state;
            end

            % Plot band powers
            cla(ax3);
            plot(ax3, time_axis, delta_all, '-o', 'LineWidth', 1.2);
            hold(ax3, 'on');
            plot(ax3, time_axis, theta_all, '-o', 'LineWidth', 1.2);
            plot(ax3, time_axis, alpha_all, '-o', 'LineWidth', 1.2);
            plot(ax3, time_axis, beta_all, '-o', 'LineWidth', 1.2);
            hold(ax3, 'off');
            title(ax3, 'Band Powers Over Time', 'Color', 'w');
            xlabel(ax3, 'Time (s)', 'Color', 'w');
            ylabel(ax3, 'Power', 'Color', 'w');
            legend(ax3, {'Delta', 'Theta', 'Alpha', 'Beta'}, 'Location', 'best', 'TextColor', 'w');
            grid(ax3, 'on');

            % Plot detected state
            cla(ax4);
            stairs(ax4, time_axis, state_num, 'LineWidth', 2, 'Color', [1 0.4 0.2]);
            ylim(ax4, [0.5 4.5]);
            yticks(ax4, [1 2 3 4]);
            yticklabels(ax4, {'Deep Sleep', 'Drowsy', 'Relaxed', 'Focused'});
            title(ax4, 'Detected State Over Time', 'Color', 'w');
            xlabel(ax4, 'Time (s)', 'Color', 'w');
            ylabel(ax4, 'State', 'Color', 'w');
            grid(ax4, 'on');

            % Spectrogram inside GUI
           cla(ax5);

[S,F,T,P] = spectrogram(filtered_signal,256,200,256,fs);

cla(ax5);
imagesc(ax5, T, F, 10*log10(P));
axis(ax5,'xy');

title(ax5,'EEG Spectrogram','Color','w');
xlabel(ax5,'Time (s)','Color','w');
ylabel(ax5,'Frequency (Hz)','Color','w');

colormap(ax5,'parula');
colorbar(ax5);
            % Table
            tableData = cell(length(time_axis), 2);
            for k = 1:length(time_axis)
                tableData{k, 1} = time_axis(k);
                tableData{k, 2} = states{k};
            end
            tblStates.Data = tableData;

            % Summary
            countFocused = sum(strcmp(states, 'Focused'));
            countRelaxed = sum(strcmp(states, 'Relaxed'));
            countDrowsy = sum(strcmp(states, 'Drowsy'));
            countSleep = sum(strcmp(states, 'Deep Sleep'));

            counts = [countSleep countDrowsy countRelaxed countFocused];
            labels = {'Deep Sleep', 'Drowsy', 'Relaxed', 'Focused'};
            [~, idx] = max(counts);
            dominantState = labels{idx};

            txtSummary.Value = { ...
                'EEG Analysis Completed'; ...
                ' '; ...
                ['Sampling Frequency: ' num2str(fs) ' Hz']; ...
                ['Total Windows: ' num2str(length(states))]; ...
                ' '; ...
                ['Focused: ' num2str(countFocused)]; ...
                ['Relaxed: ' num2str(countRelaxed)]; ...
                ['Drowsy: ' num2str(countDrowsy)]; ...
                ['Deep Sleep: ' num2str(countSleep)]; ...
                ' '; ...
                ['Dominant State: ' dominantState]};

            % State color box
            lblState.Text = upper(dominantState);
            if strcmp(dominantState, 'Focused')
                lblState.BackgroundColor = [0.85 0.2 0.2];
            elseif strcmp(dominantState, 'Relaxed')
                lblState.BackgroundColor = [0.2 0.7 0.2];
            elseif strcmp(dominantState, 'Drowsy')
                lblState.BackgroundColor = [0.9 0.7 0.1];
            elseif strcmp(dominantState, 'Deep Sleep')
                lblState.BackgroundColor = [0.2 0.4 0.9];
            else
                lblState.BackgroundColor = [0.5 0.5 0.5];
            end

        catch ME
            uialert(fig, ['Analysis Error: ' ME.message], 'Processing Error');
        end
    end

%% Clear
    function clearGUI(~, ~)
        eeg_signal = [];
        filtered_signal = [];
        time_axis = [];
        states = {};
        delta_all = [];
        theta_all = [];
        alpha_all = [];
        beta_all = [];
        state_num = [];
        selectedFile = '';

        cla(ax1);
        cla(ax2);
        cla(ax3);
        cla(ax4);
        cla(ax5);

        title(ax1, 'Original EEG Signal', 'Color', 'w');
        xlabel(ax1, 'Samples', 'Color', 'w');
        ylabel(ax1, 'Amplitude', 'Color', 'w');
        grid(ax1, 'on');

        title(ax2, 'Filtered EEG Signal', 'Color', 'w');
        xlabel(ax2, 'Samples', 'Color', 'w');
        ylabel(ax2, 'Amplitude', 'Color', 'w');
        grid(ax2, 'on');

        title(ax3, 'Band Powers Over Time', 'Color', 'w');
        xlabel(ax3, 'Time (s)', 'Color', 'w');
        ylabel(ax3, 'Power', 'Color', 'w');
        grid(ax3, 'on');

        title(ax4, 'Detected State Over Time', 'Color', 'w');
        xlabel(ax4, 'Time (s)', 'Color', 'w');
        ylabel(ax4, 'State', 'Color', 'w');
        grid(ax4, 'on');

        title(ax5, 'EEG Spectrogram', 'Color', 'w');
        xlabel(ax5, 'Time (s)', 'Color', 'w');
        ylabel(ax5, 'Frequency (Hz)', 'Color', 'w');

        lblFile.Text = 'No EDF file selected';
        tblStates.Data = cell(0,2);
        txtSummary.Value = {'Summary will appear here'};
        lblState.Text = 'NOT ANALYZED';
        lblState.BackgroundColor = [0.35 0.35 0.35];
    end

end