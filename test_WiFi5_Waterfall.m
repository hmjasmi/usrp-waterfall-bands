% Test WiFi5_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_WiFi5_Waterfall')   or just   test_WiFi5_Waterfall

%% Simulated run covers the band and shows every emitter
out = WiFi5_Waterfall('Simulate',true,'Plot',false,'Rows',10);
checkULWaterfall(out, [5150 5895], 19);
