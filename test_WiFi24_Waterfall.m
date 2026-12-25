% Test WiFi24_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_WiFi24_Waterfall')   or just   test_WiFi24_Waterfall

%% Simulated run covers the band and shows every emitter
out = WiFi24_Waterfall('Simulate',true,'Plot',false,'Rows',10);
checkULWaterfall(out, [2400 2483.5], 3);
