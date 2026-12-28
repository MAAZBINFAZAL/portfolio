function KidneyBoundary60(root,refit)
% Select KidneyIntensityResults from the frozen KiTS19 run.
% KidneyBoundary60(folder,true) repeats development selection from scratch.
% Requires Image Processing Toolbox. Never modifies Method 1.
if nargin<1
 root=uigetdir(pwd,'Select KidneyIntensityResults containing AllPatients.csv');
 if isequal(root,0),return;end
end
if nargin<2,refit=false;end
root=char(root);
T=readtable(fullfile(root,'AllPatients.csv'),'TextType','string');
assert(height(T)==60 && numel(unique(T.Patient))==60 && nnz(T.Group=="Development")==45 && nnz(T.Group=="Test")==15,'Expected original 45/15 split');
out=fullfile(fileparts(root),['KidneyBoundaryResults_' char(datetime('now','Format','yyyyMMdd_HHmmss'))]);
mkdir(out);fprintf('Saving to %s\n',out);
grid=[repmat([.36;.44;.50;.56],2,1) repelem([.15;.45],4)];
best=6; % threshold 0.44 and penalty 0.45 from 45 development masks
if refit
 ids=find(T.Group=="Development");D=zeros(numel(ids),8);
 for j=1:numel(ids)
  i=ids(j);fprintf('Development selection %d/45\n',j);
  [A,H,sp,ref]=getmask(root,T,i);
  R=niftiread(ref)==1;
  [~,D(j,:)]=refine(A,sp,grid,R);
  clear A R
 end
 [~,best]=max(mean(D,1));
 writetable(array2table([grid mean(D,1)'],'VariableNames',{'Threshold','Penalty','DevelopmentDice'}),fullfile(out,'Grid.csv'));
end
writematrix(grid(best,:),fullfile(out,'Threshold_Penalty.csv'));
Q=cell(60,1);Z=cell(60,1);
for i=1:60
 id=char(T.Patient(i));key=char(T.Group(i));
 [A,H,sp,ref]=getmask(root,T,i);
 M=refine(A,sp,grid(best,:),[]);clear A
 dest=fullfile(out,key,'Predictions');if ~isfolder(dest),mkdir(dest);end
 writeMask(fullfile(dest,[id '.nii.gz']),M,H);
 G=niftiinfo(ref);assert(isequal(G.ImageSize,H.ImageSize)&&norm(G.Transform.T-H.Transform.T,'fro')<.001);
 R=niftiread(ref)==1;
 [q,s]=measure(id,key,M,R,sp);clear M R
 q.Method1Dice=T.Dice3D(i);q.ChangePoints=100*(q.Dice3D-q.Method1Dice);q.Meets87=q.Dice3D>=.87;
 s.Patient=repmat(string(id),height(s),1);s.Group=repmat(string(key),height(s),1);
 s.PredSliceCm3=s.PredCm2*sp(1)/10;s.RefSliceCm3=s.RefCm2*sp(1)/10;
 Q{i}=q;Z{i}=s;fprintf('%02d/60 %s Dice %.2f%%\n',i,id,100*q.Dice3D);
end
P=vertcat(Q{:});writetable(P,fullfile(out,'AllPatients.csv'));writetable(vertcat(Z{:}),fullfile(out,'AllSlices.csv'));
U=[summarizeGroup(P(P.Group=="Development",:));summarizeGroup(P(P.Group=="Test",:))];
disp(U);writetable(U,fullfile(out,'Summary.csv'));
try
 f=figure('Visible','off','Color','white','Position',[50 50 1200 760]);
 guard=onCleanup(@()close(f));
 tiledlayout(2,1);
 for key=["Development","Test"]
  V=P(P.Group==key,:);nexttile;bar(100*[V.Method1Dice V.Dice3D]);hold on;yline(87,'k--');
  xticks(1:height(V));xticklabels(erase(V.Patient,"case_"));xtickangle(60);ylim([0 105]);
  ylabel('3D Dice (%)');title(key);legend('Intensity','Refined','87% goal','Location','southoutside','Orientation','horizontal');
 end
 exportgraphics(f,fullfile(out,'Comparison.png'),'Resolution',300);
catch ME
 warning('Tables and masks saved. Plot failed. %s',ME.message);
end
end
function [A,H,sp,ref]=getmask(root,T,i)
base=fullfile(root,char(T.Group(i)));name=[char(T.Patient(i)) '.nii.gz'];
file=fullfile(base,'Predictions',name);ref=fullfile(base,'References',name);
H=niftiinfo(file);sp=double(H.PixelDimensions(:)');A=niftiread(file)>0;
assert(numel(sp)==3 && all(sp>0) && mod(size(A,3),2)==0);
end
function [M,dice]=refine(A,sp,grid,R)
fit=~isempty(R);if fit,M=[];else,M=false(size(A));end
cnt=zeros(size(grid,1),2);w=size(A,3)/2;
for start=[0 w]
 B=A(:,:,start+(1:w));ii=find(B);if isempty(ii),continue;end
 [x,y,z]=ind2sub(size(B),ii);q=double([x y z]);c=mean(q,1);r=[85 52 52]./sp;
 for iter=1:4
  wt=exp(-2*sum(((q-c)./r).^2,2));c=(wt'*q)/sum(wt);
 end
 pad=ceil(6./sp)+1;lo=max(1,min(q,[],1)-pad);hi=min(size(B),max(q,[],1)+pad);
 ix=lo(1):hi(1);iy=lo(2):hi(2);iz=lo(3):hi(3);
 Y=double(B(ix,iy,iz));clear B q x y z wt ii
 for k=1:3
  a=ceil(6/sp(k));u=(-a:a)*sp(k);g=exp(-u.^2/8);dim=ones(1,3);dim(k)=numel(g);
  Y=convn(Y,reshape(g/sum(g),dim),'same');
 end
 penalty=max(0,((ix'-c(1))/r(1)).^2+((iy-c(2))/r(2)).^2+reshape(((iz-c(3))/r(3)).^2,1,1,[])-1);
 if fit,local=R(ix,iy,start+iz);end
 for j=1:size(grid,1)
  mask=Y-grid(j,2)*penalty>=grid(j,1);
  if fit
   cnt(j,:)=cnt(j,:)+[nnz(mask) nnz(mask & local)];
  else
   M(ix,iy,start+iz)=mask;
  end
 end
 clear Y penalty mask local
end
dice=[];if fit,dice=(2*cnt(:,2)./(cnt(:,1)+nnz(R)))';end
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
