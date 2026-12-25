% Test B20_DL_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_B20_DL_Waterfall')   or just   test_B20_DL_Waterfall

%% Simulated run covers the band and shows every emitter
out = B20_DL_Waterfall('Simulate',true,'Plot',false,'Rows',15);
checkULWaterfall(out, [791 821], 1);
