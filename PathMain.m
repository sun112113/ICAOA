clc
clear
close all
tic
%% 地图
G=[0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 1 1 1 1 0 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 1 1 1 1 0 0 0 0 0 1 1 1 0; 
   1 1 1 0 0 0 0 1 1 1 1 0 0 0 0 0 1 1 1 0; 
   1 1 1 0 0 0 0 1 1 1 1 0 0 0 0 0 1 1 1 0; 
   1 1 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0; 
   1 1 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0;
   0 0 0 0 0 0 0 0 0 0 1 1 1 0 0 1 1 1 0 0; 
   0 1 1 1 1 1 1 0 0 0 1 1 1 0 0 1 1 1 0 0; 
   0 1 1 1 1 1 1 0 0 0 1 1 1 0 0 1 1 1 0 0; 
   0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1 0 0; 
   0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1 0 0; 
   0 1 1 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 0 0 0 0 0; 
   0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1 0 0 0 0; 
   0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1 0 0 0 0;];

num = size(G,1);
for i=1:num/2  
    for j=1:num
        m=G(i,j);
        n=G(num+1-i,j);
        G(i,j)=n;
        G(num+1-i,j)=m;
    end
end
%% 
S = [1 1];   
E = [num num];  
G0 = G;
G = G0(S(1):E(1),S(2):E(2)); 
[Xmax,dimensions] = size(G); X_min = 1;         
dimensions = dimensions - 2;            

%% 参数设置
max_gen = 100;    % 最大迭代次数
num_polution = 50;         % 种群数量

fobj=@(x)fitness(x,G);
[Best_score,Best_pos,HBA_curve]=HBA(num_polution,max_gen,X_min,Xmax,dimensions,fobj,G);
%结果分析
Best_pos = round(Best_pos);
disp(['HBA算法寻优得到的最短路径是：',num2str(Best_score)])
route = [S(1) Best_pos E(1)];
path_HBA=generateContinuousRoute(route,G);
path_HBA=GenerateSmoothPath(path_HBA,G);  
path_HBA=GenerateSmoothPath(path_HBA,G);
% 
[Best_score,Best_pos,CAOA_curve]=CAOA(num_polution,max_gen,X_min,Xmax,dimensions,fobj,G);
%结果分析
Best_pos = round(Best_pos);
disp(['CAOA算法寻优得到的最短路径是：',num2str(Best_score)])
route = [S(1) Best_pos E(1)];
path_CAOA=generateContinuousRoute(route,G);
path_CAOA=GenerateSmoothPath(path_CAOA,G);  
path_CAOA=GenerateSmoothPath(path_CAOA,G);

[Best_score,Best_pos,FDA_curve]=GWO(num_polution,max_gen,X_min,Xmax,dimensions,fobj,G);
%结果分析
Best_pos = round(Best_pos);
disp(['HOA算法寻优得到的最短路径是：',num2str(Best_score)])
route = [S(1) Best_pos E(1)];
path_FDA=generateContinuousRoute(route,G);
path_FDA=GenerateSmoothPath(path_FDA,G);  
path_FDA=GenerateSmoothPath(path_FDA,G);

[Best_score,Best_pos,ICAOA_curve]=ICAOA(num_polution,max_gen,X_min,Xmax,dimensions,fobj,G);
%结果分析
Best_pos = round(Best_pos);
disp(['ICAOA算法寻优得到的最短路径是：',num2str(Best_score)])
route = [S(1) Best_pos E(1)];
path_ICAOA=generateContinuousRoute(route,G);
path_ICAOA=GenerateSmoothPath(path_ICAOA,G);  
path_ICAOA=GenerateSmoothPath(path_ICAOA,G);

%% 画寻优曲线
figure(1)
step = 5;
x = 1:step:length(CAOA_curve);
plot(x,HBA_curve(x),'k-o')
hold on
plot(x,CAOA_curve(x),'y-^')
hold on
plot(x,FDA_curve(x),'c-v')
hold on
plot(x,ICAOA_curve(x),'r-s')
legend('HBA','CAOA','HOA','ICAOA')
% legend('PSO','PO','FDA','IACO')
title('简单路径下各算法的收敛曲线')
set(gcf,'color','w')

%% 画路径
figure(2)
for i=1:num/2  
    for j=1:num
        m=G(i,j);
        n=G(num+1-i,j);
        G(i,j)=n;
        G(num+1-i,j)=m;
    end
end
 
n=num;
for i=1:num
    for j=1:num
        if G(i,j)==1 
            x1=j-1;y1=n-i; 
            x2=j;y2=n-i; 
            x3=j;y3=n-i+1; 
            x4=j-1;y4=n-i+1; 
             p=fill([x1,x2,x3,x4],[y1,y2,y3,y4],[0,0,0]); 
            p.LineStyle="none";
            hold on 
        else 
            x1=j-1;y1=n-i; 
            x2=j;y2=n-i; 
            x3=j;y3=n-i+1; 
            x4=j-1;y4=n-i+1; 
            p=fill([x1,x2,x3,x4],[y1,y2,y3,y4],[1,1,1]); 
            p.LineStyle="none";
            hold on 
        end 
    end 
end 
hold on

hHBA = drawPath(path_HBA, 'm');
hCAOA = drawPath(path_CAOA, 'y');
hFDA = drawPath(path_FDA, 'c');
hICAOA = drawPath(path_ICAOA, 'r');


legend([hHBA, hCAOA, hFDA, hICAOA], {'HBA','CAOA','HOA','ICAOA'});
set(gcf,'color','w')



