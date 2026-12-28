%% LE8 - Part B: Spatial and Frequency-Domain Laplacian

clc;
clear;
close all;

%% 1. Load Moon Image

I = imread('Moon.tif');

if size(I,3) == 3
    I = rgb2gray(I);
end

I = im2double(I);

[M,N] = size(I);

%% 2. Spatial-Domain Laplacian

laplacianMask = [ ...
     0  1  0;
     1 -4  1;
     0  1  0];

lapSpatial = conv2(I,laplacianMask,'same');

c = -1;

sharpSpatial = I + c*lapSpatial;

sharpSpatial = mat2gray(sharpSpatial);

%% 3. Frequency-Domain Preparation

P = 2*M;
Q = 2*N;

f = zeros(P,Q);

f(1:M,1:N) = I;

[x,y] = ndgrid(0:P-1,0:Q-1);

centeringFactor = (-1).^(x+y);

F = fft2(f .* centeringFactor);

%% 4. Frequency Distance Matrix

[u,v] = ndgrid(0:P-1,0:Q-1);

D = sqrt((u-P/2).^2 + (v-Q/2).^2);

%% 5. Frequency-Domain Laplacian Filter

H = -4*pi^2*(D.^2);

G = H .* F;

lapFreqPadded = real(ifft2(G));

lapFreqPadded = lapFreqPadded .* centeringFactor;

lapFreq = lapFreqPadded(1:M,1:N);

%% 6. Normalize Frequency-Domain Laplacian

lapFreqNorm = lapFreq / max(abs(lapFreq(:)));

%% 7. Frequency-Domain Sharpening

sharpFreq = I + c*lapFreqNorm;

sharpFreq = mat2gray(sharpFreq);

%% 8. Display Results

figure('Color','w','Position',[100 100 1400 750]);

subplot(2,3,1);

imshow(I,[0 1]);

formatImagePlot( ...
    'Original Moon Image', ...
    'Pixel Column','Pixel Row',true,true);

subplot(2,3,2);

imshow(lapSpatial,[]);

formatImagePlot( ...
    'Spatial Laplacian', ...
    'Pixel Column','Pixel Row',true,true);

subplot(2,3,3);

imshow(sharpSpatial,[0 1]);

formatImagePlot( ...
    'Spatial-Domain Sharpened Image', ...
    'Pixel Column','Pixel Row',true,true);

subplot(2,3,4);

imshow(lapFreqNorm,[-1 1]);

formatImagePlot( ...
    'Frequency-Domain Laplacian', ...
    'Pixel Column','Pixel Row',true,true);

subplot(2,3,5);

imshow(sharpFreq,[0 1]);

formatImagePlot( ...
    'Frequency-Domain Sharpened Image', ...
    'Pixel Column','Pixel Row',true,true);

subplot(2,3,6);

differenceImage = abs(sharpSpatial-sharpFreq);

imshow(differenceImage,[]);

formatImagePlot( ...
    'Absolute Difference', ...
    'Pixel Column','Pixel Row',true,true);

sgtitle('Spatial vs Frequency-Domain Laplacian Sharpening');

%% 9. Save Results

saveas(gcf,'LE8_PartB_Laplacian_Comparison.png');

save('LE8_PartB_Laplacian_Results.mat', ...
    'I','laplacianMask','lapSpatial','sharpSpatial', ...
    'lapFreq','lapFreqNorm','sharpFreq','differenceImage');