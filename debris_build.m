%% parameters
rEarth = 6371;

%% 1 check TLE
txt = readlines("debris.tle");
txt = txt(strlength(txt) > 0);
fprintf("Number of TLE: %d\n", numel(txt)/3);  
disp(txt(1:3))       

%% 2 build the scenario (simulate 3 days and sampling 60 seconds)
startTime = datetime(2026, 12, 6, 0, 0, 0);
stopTime = startTime + days(3);
sampleTime = 60; %second
sc = satelliteScenario(startTime, stopTime, sampleTime);

%% 3 import debris and use SGP4
debris = satellite(sc, "debris.tle", "OrbitPropagator", "sgp4");
fprintf("succeed to import %d debris\n", numel(debris));

%% 4 propagator: get each location of debris (inertial coordinate frame)
nT = numel(startTime:seconds(sampleTime):stopTime); %time
posDeb = zeros(3, nT, numel(debris)); %posDeb: position(x,y,z) of debris
for k = 1:numel(debris)
    posDeb(:,:,k) = states(debris(k), "CoordinateFrame", "inertial");
end
fprintf("position of debris array size: %s\n", mat2str(size(posDeb)));

%% 5 check the altitude and the orbit period if they are in LEO (200-2000 km)
altitudeKm = squeeze(vecnorm(posDeb(:,1,:)))/1e3 - rEarth; %initial height
fprintf("the range of debris height: %.0f ~ %.0f km\n", min(altitudeKm), max(altitudeKm));

%% 6 satellite definition (Formosat-8A)
tleMy = [ ...
    "FORMOSAT-8A"
    "1 66666U 25276A   26341.21217426  .00001769  00000-0  14331-3 0  9991"
    "2 66666  97.6531  52.8392 0009250  32.9570 327.2229 15.0095312956018"];
writelines(tleMy, "mysat.tle");

mySat = satellite(sc, "mysat.tle", "OrbitPropagator", "sgp4");
mySat.Name = "FORMOSAT-8A";

%% 7. propagator and check
[posMy, ~] = states(mySat, "CoordinateFrame", "inertial");
altMy = vecnorm(posMy)/1e3 - 6378.137;
fprintf("FORMOSAT-8A altitude：%.1f ~ %.1f km\n", min(altMy), max(altMy));
fprintf("position array dimension：%s\n", mat2str(size(posMy)));

%% 8. 步驟 6：整理共同時間軸
[posMy, velMy, tAxis] = states(mySat, "CoordinateFrame", "inertial");
nT = numel(tAxis);

posDeb = zeros(3, nT, numel(debris));
velDeb = zeros(3, nT, numel(debris));
for k = 1:numel(debris)
    [posDeb(:,:,k), velDeb(:,:,k)] = states(debris(k), "CoordinateFrame", "inertial");
end

fprintf("時間點數：%d（%s ~ %s）\n", nT, string(tAxis(1)), string(tAxis(end)));
fprintf("我方衛星：%s\n", mat2str(size(posMy)));
fprintf("碎片位置：%s\n", mat2str(size(posDeb)));

%% 9. 每個碎片相對我方衛星的距離
relDist = zeros(nT, numel(debris));          % [m]
for k = 1:numel(debris)
    relDist(:,k) = vecnorm(posDeb(:,:,k) - posMy)';
end

%% 10. 畫圖檢查
figure;
plot3(posMy(1,:)/1e3, posMy(2,:)/1e3, posMy(3,:)/1e3, 'r', 'LineWidth', 1.5); hold on;
for k = 1:numel(debris)
    plot3(posDeb(1,:,k)/1e3, posDeb(2,:,k)/1e3, posDeb(3,:,k)/1e3, 'Color', [0.6 0.6 0.6]);
end
[xs,ys,zs] = sphere(40);
surf(6378.137*xs, 6378.137*ys, 6378.137*zs, 'FaceAlpha', 0.2, 'EdgeColor', 'none');
axis equal; grid on;
xlabel('X [km]'); ylabel('Y [km]'); zlabel('Z [km]');
title('FORMOSAT-8A (紅) 與碎片 (灰) 軌跡，ECI');
legend('FORMOSAT-8A', 'Debris');

figure;
plot(tAxis, min(relDist,[],2)/1e3);
ylabel('距離最近碎片 [km]'); xlabel('時間');
title('任一時刻與最近碎片的距離');