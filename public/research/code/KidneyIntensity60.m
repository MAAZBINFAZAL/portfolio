function KidneyIntensity60(train,test,parent)
% EGR 532 | KiTS19 kidney tissue only (label 1).
% Click Run and select train images, then test images. No download required.
% Or call KidneyIntensity60(trainFolder,testFolder,outputParent).
% Requires MATLAB and Image Processing Toolbox. R2024b or newer recommended.
% Resume with the same folders and unmodified data. For a fresh run choose
% a different parent, or rename the entire KidneyIntensityResults folder.
% Input: case_XXXXX/imaging.nii[.gz] and segmentation.nii[.gz].
% Scores below 87% are retained. Test references are used only after prediction.
assert(exist('niftiread','file')~=0 && exist('bwconncomp','file')~=0,...
    'Image Processing Toolbox is required.');
root=pwd;
if isfolder('/MATLAB Drive/dataset'), root='/MATLAB Drive/dataset'; end
if nargin<1
    train=uigetdir(root,'Select train images (45 patient folders)');
    if isequal(train,0), return; end
end
if nargin<2
    test=uigetdir(fileparts(train),'Select test images (15 patient folders)');
    if isequal(test,0), return; end
end
if nargin<3, parent=fileparts(train); end
train=char(train); test=char(test); parent=char(parent);
dev=casesIn(train,45); held=casesIn(test,15);
assert(isempty(intersect(dev,held)),'Train and test contain the same patient.');
out=fullfile(parent,'KidneyIntensityResults'); makeDir(out);
fprintf('Saving results in %s\n',out);
cache=fullfile(out,'Checkpoints'); makeDir(cache);
figdir=fullfile(out,'ReportFigures'); makeDir(figdir);
settings=[1.5 45;2 30;2.5 15;3 0];
config=struct('train',train,'test',test,'dev',dev,'held',held,'settings',settings,'revision',1);
plan=fullfile(cache,'plan.mat');
if isfile(plan)
    a=load(plan); assert(isequal(a.config,config),'Split or settings changed. Use a fresh output folder.');
else
    save(plan,'config');
end
% Sanity check on a known count and anisotropic voxel spacing.
toy=false(3,10,10); toy(2,1:2,1:5)=true;
[t0,s0]=measure('check','check',toy,toy,[5 .5 .8]);
assert(t0.Dice3D==1 && abs(t0.PredCm3-.02)<1e-8 && abs(s0.PredCm2(2)-.04)<1e-8);
scores=zeros(45,4);
for j=1:45
    id=char(dev(j)); file=fullfile(cache,[id '_fit.mat']);
    fprintf('Fit %02d/45   %s\n',j,id); drawnow
    if ~isfile(file), fitOne(train,id,settings,file,cache); end
    q=load(file,'ds'); scores(j,:)=q.ds;
end
D=array2table(scores,'VariableNames',{'R1p5_HU45','R2_HU30','R2p5_HU15','R3_HU0'});
D.Patient=dev; writetable(D,fullfile(out,'DevelopmentGrid.csv'));
[~,best]=max(mean(scores,1)); chosen=settings(best,:);
frozen=fullfile(cache,'Frozen.mat');
if isfile(frozen)
    old=load(frozen);
    assert(isequal(old.chosen,chosen) && isequal(old.scores,scores),'Development changed. Use a fresh output folder.');
else
    save(frozen,'chosen','scores','best');
end
writetable(table(settings(:,1),settings(:,2),mean(scores,1)',median(scores,1)',(1:4)'==best,...
    'VariableNames',{'RadiusVoxels','RimHU','GridMeanDice','GridMedianDice','Selected'}),fullfile(out,'Settings.csv'));
fprintf('Development fit fixed at radius %.1f and rim threshold %g HU.\n',chosen(1),chosen(2));
groups={'Development','Test'}; patients={dev,held}; folders={train,test};
results=cell(2,1); summary=cell(2,1);
for g=1:2
    name=groups{g}; dest=fullfile(out,name);
    for sub={'Predictions','References','Slices','Figures'}
        makeDir(fullfile(dest,sub{1}));
    end
    ids=patients{g}; Q=table;
    for j=1:numel(ids)
        id=char(ids(j)); done=fullfile(cache,[id '_done.mat']);
        fprintf('%s %02d/%d   %s\n',name,j,numel(ids),id); drawnow
        paths={fullfile(dest,'Predictions',[id '.nii.gz']),...
            fullfile(dest,'References',[id '.nii.gz']),fullfile(dest,'Slices',[id '.csv']),...
            fullfile(dest,'Figures',[id '.png'])};
        if ~isfile(done) || ~all(cellfun(@isfile,paths))
            processOne(folders{g},id,name,g,best,chosen,cache,paths,done);
        end
        q=load(done,'row'); Q=[Q;q.row]; %#ok<AGROW>
        writetable(Q,fullfile(dest,'Patients.csv'));
        fprintf('   Dice %.2f%%   Predicted %.1f mL   Reference %.1f mL\n',...
            q.row.Dice3D*100,q.row.PredCm3,q.row.RefCm3);
    end
    results{g}=Q; summary{g}=summarizeGroup(Q);
    writetable(summary{g},fullfile(dest,'Summary.csv'));
end
T=vertcat(results{:}); S=vertcat(summary{:}); disp(S);
writetable(T,fullfile(out,'AllPatients.csv')); writetable(S,fullfile(out,'Summary.csv'));
allSlices=cell(height(T),1);
for j=1:height(T)
    A=readtable(fullfile(out,char(T.Group(j)),'Slices',[char(T.Patient(j)) '.csv']));
    A.Patient=repmat(T.Patient(j),height(A),1); A.Group=repmat(T.Group(j),height(A),1);
    allSlices{j}=A;
end
writetable(vertcat(allSlices{:}),fullfile(out,'AllSlices.csv'));
reportFigures(results,figdir,out,scores,best);
fprintf('Completed all 60 scans. Open %s\n',out);
end

function makeDir(folder)
if ~isfolder(folder), [ok,msg]=mkdir(folder); assert(ok,'%s',msg); end
end

function fitOne(folder,id,settings,file,cache)
[X,H,sp,I]=loadScan(folder,id);
[B,idx,hu]=intensityMask(X,sp,H.ImageSize(3),settings);
clear X
R=loadReference(folder,id,H);
[~,k]=max(reshape(sum(sum(R,3),2),[],1));
ct=single(squeeze(I(k,:,:))); clear I
Y=false(128,128,numel(idx));
for t=1:numel(idx)
    q=reshape(single(squeeze(R(idx(t),:,:))),4,128,4,[]);
    q=squeeze(mean(mean(q,1),3));
    if size(q,2)~=128, q=imresize(q,[128 128],'box'); end
    Y(:,:,t)=q>.49;
end
ds=zeros(1,4);
for t=1:4
    m=B(:,:,:,t); ds(t)=2*nnz(m&Y)/max(1,nnz(m)+nnz(Y));
end
tmp=[tempname(cache) '.mat'];
save(tmp,'ds','B','idx','hu','sp','ct','k','H'); movefile(tmp,file,'f');
end

function processOne(folder,id,name,g,best,chosen,cache,paths,done)
if g==1
    z=load(fullfile(cache,[id '_fit.mat']));
    H=z.H; sp=z.sp; ct=z.ct; k=z.k; hu=z.hu;
    M=restoreNative(z.B(:,:,:,best),z.idx,H.ImageSize); clear z
    R=loadReference(folder,id,H);
else
    [X,H,sp,I]=loadScan(folder,id);
    [B,idx,hu]=intensityMask(X,sp,H.ImageSize(3),chosen); clear X
    M=restoreNative(B,idx,H.ImageSize); clear B
    R=loadReference(folder,id,H);
    [~,k]=max(reshape(sum(sum(R,3),2),[],1));
    ct=single(squeeze(I(k,:,:))); clear I
end
[row,S]=measure(id,name,M,R,sp);
row.Band1HU=hu(1); row.Band2HU=hu(2); row.DisplaySlice=k;
row.Meets87=row.Dice3D>=.87; row.Precision=sum(S.Intersection)/sum(S.PredPixels);
row.Recall=sum(S.Intersection)/sum(S.RefPixels);
row.IoU=sum(S.Intersection)/sum(S.RefPixels+S.PredPixels-S.Intersection);
row.SliceSpacingMM=sp(1); row.RowMM=sp(2); row.ColMM=sp(3);
S.ErrorCm2=S.PredCm2-S.RefCm2; S.PredSliceCm3=S.PredCm2*sp(1)/10;
S.RefSliceCm3=S.RefCm2*sp(1)/10;
assert(abs(sum(S.PredSliceCm3)-row.PredCm3)<1e-5 && abs(sum(S.RefSliceCm3)-row.RefCm3)<1e-5);
writeMask(paths{1},M,H); writeMask(paths{2},R,H); writetable(S,paths{3});
pred=squeeze(M(k,:,:)); ref=squeeze(R(k,:,:)); clear M R
caseFigure(ct,pred,ref,row,S,paths{4});
tmp=[tempname(cache) '.mat']; save(tmp,'row','ct','pred','ref'); movefile(tmp,done,'f');
end

function writeMask(path,M,H)
H.Datatype='uint8'; H.BitsPerPixel=8; H.MultiplicativeScaling=1; H.AdditiveOffset=0;
tmp=[tempname(fileparts(path)) '.nii'];
niftiwrite(uint8(M),tmp,H,'Compressed',true);
tmp=[tmp '.gz']; h=niftiinfo(tmp);
assert(norm(H.Transform.T-h.Transform.T,'fro')<.001 && isequal(niftiread(tmp)~=0,M),...
    'Saved mask does not match source geometry or pixels: %s',path);
movefile(tmp,path,'f');
end

function S=summarizeGroup(T)
S=table(T.Group(1),height(T),mean(T.Dice3D),median(T.Dice3D),min(T.Dice3D),max(T.Dice3D),...
    nnz(T.Meets87),mean(T.AbsErrorCm3),mean(T.BiasCm3),sqrt(mean(T.BiasCm3.^2)),...
    mean(T.AreaMAEcm2),sum(T.FalseEmpty),sum(T.Empty),mean(T.BiasCm3)-1.96*std(T.BiasCm3),...
    mean(T.BiasCm3)+1.96*std(T.BiasCm3),'VariableNames',{'Group','Patients','MeanDice',...
    'MedianDice','MinimumDice','MaximumDice','AtLeast87','VolumeMAE','VolumeBias','VolumeRMSE',...
    'MeanAreaMAE','FalseEmpty','Empty','LowerAgreement','UpperAgreement'});
end

function f=canvas(w,h)
f=figure('Color','w','Visible','off','Units','pixels','Position',[30 30 w h],...
    'DefaultAxesFontName','Arial','DefaultAxesFontSize',11,'DefaultAxesLineWidth',.8,...
    'DefaultAxesBox','off','DefaultAxesTickDir','out','DefaultAxesGridAlpha',.14);
end

function imagePanel(ct,pred,ref,label)
imagesc(ct,[-150 350]); axis image off; colormap(gca,gray(256)); hold on
if any(ref(:)), contour(double(ref),[.5 .5],'Color',[1 .72 .1],'LineWidth',1.8); end
if any(pred(:)), contour(double(pred),[.5 .5],'Color',[0 .93 1],'LineWidth',1.1); end
title(label,'Interpreter','none');
end

function profile(S,k)
plot(S.Slice,S.RefCm2,'Color',[.73 .35 .02],'LineWidth',1.7); hold on
plot(S.Slice,S.PredCm2,'Color',[.01 .42 .52],'LineWidth',1.5);
xline(k,':','Color',[.3 .36 .42],'HandleVisibility','off');
xlim([1 height(S)]); ylim([0 max([S.RefCm2;S.PredCm2;1])*1.15]);
xlabel('Axial slice'); ylabel('Kidney area (cm^2)'); grid on
legend('Reference','Prediction','Location','best','Box','off');
end

function caseFigure(ct,pred,ref,row,S,file)
f=canvas(1290,730); guard=onCleanup(@()close(f));
tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');
k=row.DisplaySlice;
nexttile; imagePanel(ct,[],[],sprintf('Original CT   /   Slice %d',k));
nexttile; imagesc(ref,[0 1]); colormap(gca,gray(256)); axis image off
title(sprintf('Reference   %.2f cm^2',S.RefCm2(k)));
nexttile; imagesc(pred,[0 1]); colormap(gca,gray(256)); axis image off
title(sprintf('Prediction   %.2f cm^2',S.PredCm2(k)));
nexttile; imagePanel(ct,pred,ref,'Cyan prediction  /  Gold reference');
nexttile([1 2]); profile(S,k);
title(sprintf('Combined volume   %.1f mL predicted   /   %.1f mL reference',row.PredCm3,row.RefCm3));
sgtitle(sprintf('%s   |   %s   |   3D Dice %.2f%%',char(row.Group),char(row.Patient),100*row.Dice3D),...
    'FontWeight','bold','Interpreter','none');
exportgraphics(f,file,'Resolution',300,'BackgroundColor','white');
end

function publishFigure(f,folder,key)
base=fullfile(folder,key);
exportgraphics(f,[base '.png'],'Resolution',400,'BackgroundColor','white');
try
    exportgraphics(f,[base '.pdf'],'ContentType','vector','BackgroundColor','white');
catch ex
    warning('PDF fallback for %s: %s',key,ex.message);
    exportgraphics(f,[base '.pdf'],'ContentType','image','Resolution',350,'BackgroundColor','white');
end
close(f);
end

function reportFigures(results,folder,out,scores,best)
teal=[.01 .43 .43]; red=[.73 .28 .11]; ink=[.13 .23 .32];
colors=[.21 .37 .59;teal];
f=canvas(1400,800); tiledlayout(f,2,1,'Padding','compact','TileSpacing','compact');
for g=1:2
    t=results{g}; n=height(t); nexttile;
    b=bar(1:n,100*t.Dice3D,.77,'FaceColor','flat','EdgeColor','none');
    c=repmat(red,n,1); c(t.Meets87,:)=repmat(teal,nnz(t.Meets87),1); b.CData=c;
    hold on; yline(87,'--','Color',ink,'LineWidth',1.5);
    xticks(1:n); xticklabels(extractAfter(t.Patient,'case_')); xtickangle(55);
    ylabel('3D Dice (%)'); ylim([0 105]); xlim([.25 n+.75]); grid on; set(gca,'XGrid','off');
    title(sprintf('%s    |    Mean %.2f%%    Median %.2f%%    At least 87%%: %d of %d',...
        char(t.Group(1)),100*mean(t.Dice3D),100*median(t.Dice3D),nnz(t.Meets87),n));
end
sgtitle('Kidney tissue overlap   /   Dashed line at 87%','FontWeight','bold');
publishFigure(f,folder,'01_DiceByPatient');

f=canvas(1250,900); tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
for g=1:2
    t=results{g}; name=char(t.Group(1)); p=t.PredCm3; r=t.RefCm3;
    hi=ceil(max([p;r;1])/100)*100; nexttile;
    plot([0 hi],[0 hi],'--','Color',ink); hold on
    scatter(r,p,44,colors(g,:),'filled'); axis square; xlim([0 hi]); ylim([0 hi]); grid on
    xlabel('Reference volume (mL)'); ylabel('Predicted volume (mL)');
    title(sprintf('%s   |   MAE %.1f mL',name,mean(abs(p-r))));
    nexttile; d=p-r; bias=mean(d); h=1.96*std(d);
    scatter((p+r)/2,d,44,colors(g,:),'filled'); hold on; grid on
    pad=max(10,.15*rangeLocal([d;bias+h;bias-h]));
    ylim([min([d;bias-h])-pad max([d;bias+h])+pad]);
    yline(bias,'-','Color',ink,'LineWidth',1.5);
    yline(bias+h,'--','Color',red); yline(bias-h,'--','Color',red);
    xlabel('Mean of both volumes (mL)'); ylabel('Prediction minus reference (mL)');
    title(sprintf('%s   |   Bias %+.1f   Limits %.1f to %.1f mL',name,bias,bias-h,bias+h));
end
sgtitle('Volume agreement   /   Identity line and Bland-Altman limits','FontWeight','bold');
publishFigure(f,folder,'02_VolumeAgreement');

f=canvas(1260,740); tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
for g=1:2
    t=results{g}; nexttile;
    [~,ix]=sort(t.Dice3D); x=1:height(t);
    stem(x,t.BiasCm3(ix),'filled','Color',colors(g,:),'MarkerSize',4); grid on
    ylabel('Signed volume error (mL)'); xlabel('Patient rank by increasing Dice');
    title(sprintf('%s   |   Volume error',char(t.Group(1))));
    nexttile; scatter(t.AreaMAEcm2,100*t.Dice3D,45,colors(g,:),'filled'); grid on
    xlabel('Mean absolute slice area error (cm^2)'); ylabel('3D Dice (%)'); ylim([0 103]);
    title(sprintf('%s   |   False detections on %d of %d empty slices',char(t.Group(1)),sum(t.FalseEmpty),sum(t.Empty)));
end
sgtitle('Patient-level errors across all native slices','FontWeight','bold');
publishFigure(f,folder,'03_MeasurementErrors');

f=canvas(1040,560); hold on
for j=1:4
    x=j+linspace(-.16,.16,size(scores,1))';
    scatter(x,100*scores(:,j),18,[.44 .57 .67],'filled');
    plot(j+[-.23 .23],100*mean(scores(:,j))*[1 1],'-','Color',ink,'LineWidth',3);
end
plot(best,100*mean(scores(:,best)),'o','Color',red,'MarkerSize',14,'LineWidth',2);
xticks(1:4); xticklabels({'1.5 / 45','2.0 / 30','2.5 / 15','3.0 / 0'});
xlabel('Expansion radius (grid voxels) / rim threshold (HU)'); ylabel('Development grid Dice (%)');
xlim([.5 4.5]); ylim([0 103]); grid on
title('Development only   |   Mean shown by bars, selected setting circled');
publishFigure(f,folder,'04_DevelopmentSelection');

for g=1:2
    t=results{g}; [~,order]=sort(t.Dice3D);
    picks=order([1 ceil(height(t)/2) end]); labels={'Lowest','Median','Highest'};
    f=canvas(1220,1030); tiledlayout(f,3,3,'TileSpacing','compact','Padding','compact');
    for j=1:3
        id=char(t.Patient(picks(j))); name=char(t.Group(1));
        z=load(fullfile(out,'Checkpoints',[id '_done.mat']));
        s=readtable(fullfile(out,name,'Slices',[id '.csv']));
        nexttile; imagePanel(z.ct,[],[],sprintf('%s  %s  /  Slice %d',labels{j},id,z.row.DisplaySlice));
        nexttile; imagePanel(z.ct,z.pred,z.ref,sprintf('3D Dice %.2f%%',100*z.row.Dice3D));
        nexttile; profile(s,z.row.DisplaySlice); title(sprintf('Volume error %+.1f mL',z.row.BiasCm3));
    end
    sgtitle([name '   |   Cyan prediction and gold reference at maximum reference area'],'FontWeight','bold');
    publishFigure(f,folder,sprintf('%02d_%sExamples',4+g,name));
end
end

function d=rangeLocal(x)
d=max(x)-min(x);
end
function ids=casesIn(folder,n)
s=dir(fullfile(folder,'case_*')); ids=sort(string({s([s.isdir]).name})');
assert(numel(ids)==n,'Expected %d case folders in %s. Found %d.',n,folder,numel(ids));
for k=1:n
    assert(~isempty(regexp(char(ids(k)),'^case_[0-9]{5}$','once')),'Unexpected case name.');
    locate(folder,char(ids(k)),'imaging'); locate(folder,char(ids(k)),'segmentation');
end
end

function file=locate(folder,id,kind)
file=fullfile(folder,id,[kind '.nii.gz']);
if ~isfile(file), file=file(1:end-3); end
assert(isfile(file),'Missing NIfTI file: %s',file);
end

function [X,H,sp,I]=loadScan(folder,id)
file=locate(folder,id,'imaging'); H=niftiinfo(file); sp=double(H.PixelDimensions(:)');
assert(numel(sp)==3 && all(sp>0) && H.ImageSize(2)==512 && mod(H.ImageSize(3),4)==0,'Expected native KiTS19 geometry.');
assert(any(strcmpi(H.SpaceUnits,{'Millimeter','Unknown'})) && ...
    max(abs(H.Transform.T(1:3,1:3)./sp'-[0 0 -1;0 -1 0;-1 0 0]),[],'all')<.01,'Unexpected orientation or spacing.');
assert(ismember(H.MultiplicativeScaling,[0 1]) && H.AdditiveOffset==0,'Expected native HU.');
I=niftiread(file); X=smallCT(I);
end

function R=loadReference(folder,id,H)
file=locate(folder,id,'segmentation'); G=niftiinfo(file);
assert(isequal(G.ImageSize,H.ImageSize) && norm(G.Transform.T-H.Transform.T,'fro')<.001,'Reference geometry mismatch.');
R=niftiread(file)==1;
end
function [M,idx,selectedHU]=intensityMask(X,sp,W,variants)
% Input: 128 x 128 x slices in HU. No reference mask is accepted here.
% 3D thresholding, morphology, bilateral component selection, rim expansion.
step=max(1,round(3/sp(1))); idx=1:step:size(X,3);
grid=[sp(2)*4 sp(3)*W/128 sp(1)*step];
rr=43:110; cc={11:58,118:-1:71};
C=cell(1,2); A=cell(1,2);
for side=1:2
    A{side}=X(rr,cc{side},idx);
    C{side}=findSeeds(A{side},grid);
end
M=false(128,128,numel(idx),size(variants,1)); selectedHU=[NaN NaN];
for side=1:2
    F=C{side}; G=C{3-side}; a=A{side};
    if isempty(F), continue; end
    score=[F.cost];
    for k=1:numel(F)
        penalty=3;
        if ~isempty(G)
            match=(([G.z]-F(k).z)*grid(3)/35).^2 + ...
                abs([G.hu]-F(k).hu)/40 + ([G.cost]-min([G.cost]));
            penalty=min([penalty match]);
        end
        score(k)=score(k)+penalty;
    end
    [~,j]=min(score);
    if F(j).cost>12, continue; end
    selectedHU(side)=F(j).cut;
    seed=false(size(a)); seed(F(j).pixels)=true;
    distance=bwdist(seed);
    for v=1:size(variants,1)
        near=distance<=variants(v,1) & a>=variants(v,2) & a<=320;
        M(rr,cc{side},:,v)=majority(seed|near);
    end
end
end

function b=majority(a)
% 11 or more foreground neighbors including self in a 3 x 3 x 3 box.
b=convn(single(a),ones(3,3,3,'single'),'same')>=11;
end

function F=findSeeds(a,grid)
F=struct('pixels',{},'cost',{},'z',{},'hu',{},'cut',{});
for cut=[40 55 70 85 100 115 130 145 160 180 200]
    b=a>=cut & a<315;
    L=bwconncomp(b & majority(b),6);
    for j=1:L.NumObjects
        p=L.PixelIdxList{j}; volume=numel(p)*prod(grid)/1000;
        if volume<=11 || volume>470, continue; end
        [r,c,z]=ind2sub(size(a),p);
        low=[min(r),min(c),min(z)]; high=[max(r),max(c),max(z)];
        dims=(high-low+1).*grid;
        if max(dims)>200, continue; end
        hu=mean(double(a(p)));
        % Penalize location, physical extent, volume and atypical attenuation.
        cost=((mean(r)+41-75)/15)^2+((mean(c)+9-40)/10)^2+...
            ((dims(3)-100)/48)^2+((dims(1)-63)/34)^2+...
            ((dims(2)-59)/34)^2+(log(volume/130)/1.25)^2;
        cost=cost+max(0,125-hu)/35+max(0,hu-255)/25;
        fill=volume*1000/prod(dims);
        box=a(low(1):high(1),low(2):high(2),low(3):high(3));
        mask=false(high-low+1);
        mask(sub2ind(high-low+1,r-low(1)+1,c-low(2)+1,z-low(3)+1))=true;
        contact=nnz(box>=310 & convn(single(mask),ones(3,3,3,'single'),'same')>0)/numel(p);
        cost=cost+min(30,70*contact)+max(0,.28-fill)*16;
        F(end+1)=struct('pixels',p,'cost',cost,'z',mean(z),'hu',hu,'cut',cut); %#ok<AGROW>
    end
end
end
function X=smallCT(I)
% Axial box averaging. Case 00160 has 796 columns.
w=size(I,3)/4;
X=zeros(128,128,size(I,1),'single');
for k=1:size(I,1)
    a=reshape(single(squeeze(I(k,:,:))),4,128,4,w);
    a=squeeze(mean(mean(a,1),3));
    if w~=128, a=imresize(a,[128 128],'box'); end
    a=min(350,max(-150,a));
    y=round(a); ties=abs(y-a)==.5 & mod(y,2)~=0;
    y(ties)=fix(a(ties)); X(:,:,k)=y;
end
end
function M=restoreNative(B,idx,sz)
M=false(sz);
step=idx(2)-idx(1);
for k=1:sz(1)
    pos=min(numel(idx),1+(k-1)/step);
    lo=floor(pos); hi=min(lo+1,numel(idx)); t=single(pos-lo);
    q=single(B(:,:,lo)).*(1-t)+single(B(:,:,hi)).*t;
    M(k,:,:)=reshape(imresize(q,sz(2:3),'bilinear')>=.5,1,sz(2),sz(3));
end
end
function [T,S]=measure(id,key,M,R,sp)
p=reshape(sum(sum(M,3),2),[],1);
r=reshape(sum(sum(R,3),2),[],1);
tp=reshape(sum(sum(M&R,3),2),[],1);
unit=sp(2)*sp(3)/100; vp=sum(p)*unit*sp(1)/10; vr=sum(r)*unit*sp(1)/10;
S=table((1:numel(p))',p,r,tp,p*unit,r*unit,2*tp./(p+r),...
    'VariableNames',{'Slice','PredPixels','RefPixels','Intersection','PredCm2','RefCm2','Dice'});
T=table(string(id),string(key),2*sum(tp)/sum(p+r),vp,vr,vp-vr,abs(vp-vr),...
    mean(abs(p-r))*unit,nnz(r==0&p>0),nnz(r==0),...
    'VariableNames',{'Patient','Group','Dice3D','PredCm3','RefCm3','BiasCm3','AbsErrorCm3','AreaMAEcm2','FalseEmpty','Empty'});
end
