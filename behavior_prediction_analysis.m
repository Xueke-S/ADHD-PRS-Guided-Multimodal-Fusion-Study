%% run_behavior_prediction_demo.m
% Demo code for repeated 10-fold cross-validation behavioral prediction.
close all; clear; clc;

%% ------------------------------------------------------------------------
% Load demo data
% -------------------------------------------------------------------------
dataFile = fullfile('demo_data', 'demo_data2.xlsx');
T = readtable(dataFile);

%% ------------------------------------------------------------------------
% Behavioral variables
% -------------------------------------------------------------------------
behavior_name = { ...
    'attention_problems', ...
    'ADHD_score', ...
    'anxiety_disorder', ...
    'overall_cognitive_composite', ...
    'working_memory', ...
    'reading'};

for i = 1:numel(behavior_name)
    if ~ismember(behavior_name{i}, T.Properties.VariableNames)
        error('Behavioral variable not found in demo data: %s', behavior_name{i});
    end
end

%% ------------------------------------------------------------------------
% Extract ROI-level imaging features
% -------------------------------------------------------------------------
varNames = T.Properties.VariableNames;

fALFF_cols = startsWith(varNames, 'fALFF_feature_');
GMV_cols   = startsWith(varNames, 'GMV_feature_');
FNC_cols  = startsWith(varNames, 'FNC_feature_');

multimodal_data = cell(3,1);
multimodal_data{1} = T{:, fALFF_cols};
multimodal_data{2} = T{:, GMV_cols};
multimodal_data{3} = T{:, FNC_cols};

modal_name = {'fALFF','GMV','FNC'};

%% ------------------------------------------------------------------------
% Prediction parameters
% -------------------------------------------------------------------------
kfold   = 10;
rep     = 50;

n_behavior = numel(behavior_name);

pred_r = zeros(n_behavior, rep);
pred_p = zeros(n_behavior, rep);

feature_weight_pos = cell(3,1);
feature_weight_neg = cell(3,1);

for j = 1:3
    feature_weight_pos{j} = zeros(n_behavior, size(multimodal_data{j},2));
    feature_weight_neg{j} = zeros(n_behavior, size(multimodal_data{j},2));
end

%% ------------------------------------------------------------------------
% Repeated 10-fold cross-validation
% -------------------------------------------------------------------------
for r = 1:rep

    fprintf('Repeat %d/%d\n', r, rep);

    for i = 1:n_behavior

        metrics = T.(behavior_name{i});

        % Remove subjects with missing behavioral values
        na_ind = isnan(metrics);
        metrics_valid = metrics(~na_ind);

        data_valid = cell(3,1);
        for j = 1:3
            data_valid{j} = multimodal_data{j}(~na_ind,:);
        end

        y_pred = zeros(size(metrics_valid));

        indices = crossvalind('kfold', size(metrics_valid,1), kfold);

        for n = 1:kfold

            test  = (indices == n);
            train = ~test;

            feature_mat = cell(3,2);

            for j = 1:3

                % Feature screening is performed only in the training set.
                [r_tmp, p_tmp] = corr(data_valid{j}(train,:), metrics_valid(train), ...
                    'rows', 'pairwise');

                pos_mask = (p_tmp' < 0.1) & (r_tmp' > 0);
                neg_mask = (p_tmp' < 0.1) & (r_tmp' < 0);

                feature_weight_pos{j}(i,:) = feature_weight_pos{j}(i,:) + double(pos_mask);
                feature_weight_neg{j}(i,:) = feature_weight_neg{j}(i,:) + double(neg_mask);

                % Average selected positive features.
                % This uses mean rather than sum to match the manuscript method.
                if any(pos_mask)
                    feature_mat{j,1} = mean(data_valid{j}(:,pos_mask),2);
                else
                    feature_mat{j,1} = zeros(size(metrics_valid));
                end

                % Average selected negative features.
                if any(neg_mask)
                    feature_mat{j,2} = mean(data_valid{j}(:,neg_mask),2);
                else
                    feature_mat{j,2} = zeros(size(metrics_valid));
                end
            end

            % Six summarized predictors:
            % fALFF_pos, fALFF_neg, GMV_pos, GMV_neg, sFNC_pos, sFNC_neg
            X_all = [ ...
                feature_mat{1,1}, feature_mat{1,2}, ...
                feature_mat{2,1}, feature_mat{2,2}, ...
                feature_mat{3,1}, feature_mat{3,2}, ...
                ones(size(metrics_valid))];

            % Remove all-zero predictor columns, while keeping the intercept.
            X_mask = (sum(X_all == 0) == size(X_all,1));
            X_all(:,X_mask) = [];

            beta = regress(metrics_valid(train), X_all(train,:));

            y_pred(test) = X_all(test,:) * beta;
        end

        [pred_r(i,r), pred_p(i,r)] = corr(y_pred, metrics_valid, 'rows', 'complete');
    end
end

%% ------------------------------------------------------------------------
% Summarize prediction results
% -------------------------------------------------------------------------
pred_r_mean = mean(pred_r,2);
pred_r_sd   = std(pred_r,0,2);

result_table = table();
result_table.Behavior = behavior_name(:);
result_table.Mean_r = pred_r_mean;
result_table.SD_r = pred_r_sd;

%% ------------------------------------------------------------------------
% Calculate feature hit rates
% -------------------------------------------------------------------------
feature_hit_rate_pos = cell(3,1);
feature_hit_rate_neg = cell(3,1);

for j = 1:3
    feature_hit_rate_pos{j} = feature_weight_pos{j} / (rep * kfold);
    feature_hit_rate_neg{j} = feature_weight_neg{j} / (rep * kfold);
end

%% ------------------------------------------------------------------------
% Save prediction summary
% -------------------------------------------------------------------------
outDir = 'example_outputs';

if ~exist(outDir, 'dir')
    mkdir(outDir);
end

predictionFile = fullfile(outDir, 'demo_behavior_prediction_results.csv');
writetable(result_table, predictionFile);

%% ------------------------------------------------------------------------
% Save feature hit-rate table
% -------------------------------------------------------------------------
hit_rows = {};
row_id = 0;

for i = 1:n_behavior
    for j = 1:3

        switch j
            case 1
                roi_names = varNames(fALFF_cols);
            case 2
                roi_names = varNames(GMV_cols);
            case 3
                roi_names = varNames(FNC_cols);
        end

        for k = 1:numel(roi_names)
            row_id = row_id + 1;

            pos_rate = feature_hit_rate_pos{j}(i,k);
            neg_rate = feature_hit_rate_neg{j}(i,k);

            hit_rows{row_id,1} = behavior_name{i};
            hit_rows{row_id,2} = modal_name{j};
            hit_rows{row_id,3} = roi_names{k};
            hit_rows{row_id,4} = pos_rate;
            hit_rows{row_id,5} = neg_rate;
            hit_rows{row_id,6} = max(pos_rate, neg_rate);
            hit_rows{row_id,7} = max(pos_rate, neg_rate) >= 0.80;
        end
    end
end

hit_rate_table = cell2table(hit_rows, 'VariableNames', { ...
    'Behavior', ...
    'Modality', ...
    'ROI_Feature', ...
    'Positive_HitRate', ...
    'Negative_HitRate', ...
    'Max_HitRate', ...
    'ReliableFeature_HitRate_GE_0p80'});

hitRateFile = fullfile(outDir, 'demo_behavior_prediction_hit_rates.csv');
writetable(hit_rate_table, hitRateFile);

fprintf('\nBehavior prediction demo completed.\n');
fprintf('Prediction results saved to: %s\n', predictionFile);
fprintf('Feature hit rates saved to: %s\n', hitRateFile);