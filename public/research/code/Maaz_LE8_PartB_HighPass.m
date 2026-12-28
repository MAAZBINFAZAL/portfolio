%% LE8 - Part B: Frequency-Domain High-Pass Filters

clc;
clear;
close all;

%% 1. Load Image

I = imread('TestPattern.tif');

if size(I,3) == 3
    I = rgb2gray(I);
end

I = im2double(I);

[M,N] = size(I);

%% 2. Zero Padding

P = 2*M;
Q = 2*N;

f = zeros(P,Q);
f(1:M,1:N) = I;

%% 3. Centered Fourier Transform

[x,y] = ndgrid(0:P-1,0:Q-1);

centeringFactor = (-1).^(x+y);

F = fft2(f .* centeringFactor);

%% 4. Frequency Distance Matrix

[u,v] = ndgrid(0:P-1,0:Q-1);

D = sqrt((u-P/2).^2 + (v-Q/2).^2);

%% 5. Filter Parameters

cutoffValues = [30 60 160];

n = 2;

numFilters = length(cutoffValues);

IHPF_images = cell(1,numFilters);
BHPF_images = cell(1,numFilters);
GHPF_images = cell(1,numFilters);

%% 6. Apply High-Pass Filters

for k = 1:numFilters

    D0 = cutoffValues(k);

    % Ideal High-Pass Filter
    H_Ideal = double(D > D0);

    % Butterworth High-Pass Filter
    H_Butterworth = 1 ./ ...
        (1 + (D0 ./ max(D,eps)).^(2*n));

    % Gaussian High-Pass Filter
    H_Gaussian = 1 - exp(-(D.^2)/(2*D0^2));

    % Ideal HPF
    G = H_Ideal .* F;
    g = real(ifft2(G));
    g = g .* centeringFactor;
    IHPF_images{k} = g(1:M,1:N);

    % Butterworth HPF
    G = H_Butterworth .* F;
    g = real(ifft2(G));
    g = g .* centeringFactor;
    BHPF_images{k} = g(1:M,1:N);

    % Gaussian HPF
    G = H_Gaussian .* F;
    g = real(ifft2(G));
    g = g .* centeringFactor;
    GHPF_images{k} = g(1:M,1:N);

end

%% 7. Ideal High-Pass Filter Figure

idealLimit = max(cellfun(@(A) max(abs(A(:))), IHPF_images));

figure('Color','w','Position',[100 100 1200 650]);

subplot(2,2,1);
imshow(I,[0 1]);
formatImagePlot('Original Image', ...
    'Pixel Column','Pixel Row',true,true);

for k = 1:numFilters

    subplot(2,2,k+1);

    imshow(IHPF_images{k},[-idealLimit idealLimit]);

    formatImagePlot( ...
        sprintf('IHPF: D0 = %d',cutoffValues(k)), ...
        'Pixel Column','Pixel Row',true,true);

end

sgtitle('Ideal High-Pass Filter Comparison');

saveas(gcf,'LE8_PartB_IHPF.png');

%% 8. Butterworth High-Pass Filter Figure

butterLimit = max(cellfun(@(A) max(abs(A(:))), BHPF_images));

figure('Color','w','Position',[100 100 1200 650]);

subplot(2,2,1);
imshow(I,[0 1]);
formatImagePlot('Original Image', ...
    'Pixel Column','Pixel Row',true,true);

for k = 1:numFilters

    subplot(2,2,k+1);

    imshow(BHPF_images{k},[-butterLimit butterLimit]);

    formatImagePlot( ...
        sprintf('BHPF: D0 = %d',cutoffValues(k)), ...
        'Pixel Column','Pixel Row',true,true);

end

sgtitle('Butterworth High-Pass Filter (Order 2)');

saveas(gcf,'LE8_PartB_BHPF_Order2.png');

%% 9. Gaussian High-Pass Filter Figure

gaussianLimit = max(cellfun(@(A) max(abs(A(:))), GHPF_images));

figure('Color','w','Position',[100 100 1200 650]);

subplot(2,2,1);
imshow(I,[0 1]);
formatImagePlot('Original Image', ...
    'Pixel Column','Pixel Row',true,true);

for k = 1:numFilters

    subplot(2,2,k+1);

    imshow(GHPF_images{k},[-gaussianLimit gaussianLimit]);

    formatImagePlot( ...
        sprintf('GHPF: D0 = %d',cutoffValues(k)), ...
        'Pixel Column','Pixel Row',true,true);

end

sgtitle('Gaussian High-Pass Filter Comparison');

saveas(gcf,'LE8_PartB_GHPF.png');

%% 10. Save Results

save('LE8_PartB_HighPass_Results.mat', ...
    'I','cutoffValues','n', ...
    'IHPF_images','BHPF_images','GHPF_images');