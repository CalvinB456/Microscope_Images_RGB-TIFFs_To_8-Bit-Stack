// New macro for making stacked TIFF files
// This is for when the file is a single pane RGB TIFF image, also works with an RGB stack
// Batch mode scans through subfolders, searching for image names ending with CH1, CH2, CH3, or CH4, then stacks the ones the user wants and pseudocolors them
// Made by Calvin Brooks
// Started development 4/22/26
// This macro does contain some AI generated code
// Note: this macro does not work for Z stack or time series images (yet)



// Instructions and user inputs
Dialog.create("Read Me");
Dialog.addMessage("This macro assumes that the image file names end with _CH1, _CH2, _CH3, or _CH4");
Dialog.addMessage("Batch mode works through subfolders, select the highest order folder");
Dialog.addCheckbox("Batch Mode", false);
Dialog.addCheckbox("Draw ROIs now", false);
//Dialog.addCheckbox("Analyze now", false);
Dialog.addMessage("Choose which channels to merge");
Dialog.addChoice("CH1", newArray("Blue", "Green", "Red", "Cyan", "Do Not Stack"), "Do Not Stack");
Dialog.addChoice("CH2", newArray("Blue", "Green", "Red", "Cyan", "Do Not Stack"), "Do Not Stack");
Dialog.addChoice("CH3", newArray("Blue", "Green", "Red", "Cyan", "Do Not Stack"), "Do Not Stack");
Dialog.addChoice("CH4", newArray("Blue", "Green", "Red", "Cyan", "Do Not Stack"), "Do Not Stack");
Dialog.addMessage("Click OK to continue");
Dialog.show();





// Gather and define user inputs
Batch = Dialog.getCheckbox();
ROIs = Dialog.getCheckbox();
//Analysis = Dialog.getCheckbox();
CH1 = Dialog.getChoice();
CH2 = Dialog.getChoice();
CH3 = Dialog.getChoice();
CH4 = Dialog.getChoice();

// Ignore automated analysis, I thought I had it working so I added it to the main macro but apparently not
Analysis = false

// This one is used to define which images to open
channels = newArray("CH1", "CH2", "CH3", "CH4");

// This one takes the defined user inputs and combines them to a single series
choices  = newArray(CH1, CH2, CH3, CH4);

// If you want to do an analysis: what do you actually want to analyze
// NOTE: Run analysis AFTER saving the stacked image, since Coloc2 requires unstacking the image
if (Analysis) {
	Dialog.create("Define Analysis");
	Dialog.addMessage("What analysis would you like to perform?");
	Dialog.addCheckbox("Integrated Density", true);
	Dialog.addCheckbox("Colocalization", false);
	Dialog.show();
	
	Intden = Dialog.getCheckbox();
	Coloc = Dialog.getCheckbox();
	
	if (Intden) {
		Dialog.create("Set your measurements");
		Dialog.addMessage("Area, mean/min/max grey value, and integrated density are always on"); //These options are the ones we normally use, other choices given just in case
		Dialog.addCheckbox("Standard Deviation", false);
		Dialog.addCheckbox("Modal Gray Value", false);
		Dialog.addCheckbox("Centroid", false);
		Dialog.addCheckbox("Center of Mass", false);
		Dialog.addCheckbox("Perimeter", false);
		Dialog.addCheckbox("Bounding Rectangle", false);
		Dialog.addCheckbox("Fit Ellipse", false);
		Dialog.addCheckbox("Shape Descriptors", false);
		Dialog.addCheckbox("Feret's Diameter", false);
		Dialog.addCheckbox("Median", false);
		Dialog.addCheckbox("Skewness", false);
		Dialog.addCheckbox("Kurtosis", false);
		Dialog.addCheckbox("Area Fraction", false);
		Dialog.show();
		
		standard = Dialog.getCheckbox();
		modal = Dialog.getCheckbox();
		centroid = Dialog.getCheckbox();
		center = Dialog.getCheckbox();
		perimeter = Dialog.getCheckbox();
		bounding = Dialog.getCheckbox();
		fit = Dialog.getCheckbox();
		shape = Dialog.getCheckbox();
		ferets = Dialog.getCheckbox();
		median = Dialog.getCheckbox();
		skewness = Dialog.getCheckbox();
		kurtosis = Dialog.getCheckbox();
		area_fraction = Dialog.getCheckbox();
		
		// Define measurements
		Measurements =
			"area " +
			"mean " +
			"min " +
			"integrated ";
		
		
		if (standard)      Measurements += "standard ";
		if (modal)         Measurements += "modal ";
		if (centroid)      Measurements += "centroid ";
		if (center)        Measurements += "center ";
		if (perimeter)     Measurements += "perimeter ";
		if (bounding)      Measurements += "bounding ";
		if (fit)           Measurements += "fit ";
		if (shape)         Measurements += "shape ";
		if (ferets)        Measurements += "feret's ";
		if (median)        Measurements += "median ";
		if (skewness)      Measurements += "skewness ";
		if (kurtosis)      Measurements += "kurtosis ";
		if (area_fraction) Measurements += "area_fraction ";
	
	// Set measurements
	run("Set Measurements...", Measurements + "display redirect=None decimal=3");
	
	}
	
	if (Coloc) {
		Dialog.create("Settings for colocalization");
		Dialog.addMessage("Channels for colocalization analysis:");
		Dialog.addMessage("Choose only two channels");
		Dialog.addChoice("Channel 1", newArray("CH1", "CH2", "CH3", "CH4"), "CH2");
		Dialog.addChoice("Channel 2", newArray("CH1", "CH2", "CH3", "CH4"), "CH3");
		Dialog.addMessage("          ");
		Dialog.addNumber("Rolling Ball Background Subtraction", 
			50,            // Default
			0,             // Decimals
			4,             // Width of text box
			"Pixels"       // Units
			);
		Dialog.addNumber("Point Spread Function", 
			10,           // Default
			1,            // Decimals
			4,            // Width of text box
			"PSF"         // Units
			);
		Dialog.addNumber("Costes Randomizations", 
			100,             // Default
			0,               // Decimals
			3,               // Width of text box
			"Randomizations" // Units
			);
		Dialog.show();
			
			
			
		Channel_1 = Dialog.getChoice();
		Channel_2 = Dialog.getChoice();
		Background = Dialog.getNumber();
		PSF = Dialog.getNumber();
		Costes = Dialog.getNumber();
		
		
		// Define arguments for colocalization
		// These remain constant for all images
		colocConstants =
    		" threshold_regression=Costes" +
    		" li_histogram_channel_1" +
    		" li_histogram_channel_2" +
    		" li_icq" +
    		" spearman's_rank_correlation" +
    		" manders'_correlation" +
    		" kendall's_tau_rank_correlation" +
    		" 2d_intensity_histogram" +
    		" costes'_significance_test" +
    		" psf=" + PSF +
    		" costes_randomisations=" + Costes;

		if (ROIs){
			ROIoption = "[ROI Manager]";
		 }else{
			ROIoption ="<None>";
		 }
		
		// Print functions can be enabled for troubleshooting
		print("Background Subtraction: " + Background + "Pixels");
		print("PSF: " + PSF);
		print("Costes: " + Costes + "Randomizations");
	}
		
	
	
}

// These helper functions are necessary whether batch mode is enabled or not:

// Function for if you want to do analysis
	function analyzeImage() {
		ImageName = getTitle(); // Save image name
  
		if (Intden){ 
			// Define save path
			// Follows same logic as image save path
    		saveIntDen = savePath + folderName + "_IntDen.csv";
    
    		// for loop to go through each slice, getting measurements
    		for (h = 1; h <= nSlices; h++) {
    				setSlice(h);
    				run("Measure");
    		 }
	
    		// Save results for each image and close image and results window before starting next one
    		selectWindow("Results");
    		saveAs("Results", saveIntDen);
    		close("Results");
    		selectWindow(ImageName);
		 }
		
		if (Coloc){
			// Define save path
			// Follow same logic as image save path
			saveColoc = savePath + folderName + "_Coloc.txt";
			
			// Background subtraction applied to all channels
			run("Subtract Background...", "rolling=" + Background + " stack");
			
			// Unstack images
			run("Stack to Images");
			
			// Get prefix for title
			Imagetitle = getTitle();
			pos = lastIndexOf(Imagetitle, "_CH");
			prefix = substring(Imagetitle, 0, pos);
			
			// Input for user chosen channels
			channel1Title = prefix + "_" + Channel_1 + ".tif";
			channel2Title = prefix + "_" + Channel_2 + ".tif";
			
			// Incorporate channels into colocalization arguments
			// Channel name changes for each image
			colocOptions =
    			"channel_1=" + channel1Title +
    			" channel_2=" + channel2Title +
    			" roi_or_mask=" + ROIoption +
    			colocConstants;
    		
    		// Print functions can be enabled for troubleshooting
    		print("run(" + "Coloc 2" + "," + colocOptions);
    		
    		// Run colocalization with all arguments	
    		run("Coloc 2", colocOptions);
			
			// Results for colocalization go into the log
			selectWindow("Log");
			saveAs("Text", saveColoc);
			run("Clear Log");
			
			// Temp restack images, only needed to close the images faster
			run("Images to Stack", "use");
			selectWindow("Stack");
		 }
		// Leaves active window as the image, so that it can be closed before the next process starts
		
	}

// Helper function to find file by suffix, regardless of syntax
	function findFile(dir, suffix){
    	list = getFileList(dir);
    	suffix = toLowerCase(suffix);
    	for (i = 0; i < list.length; i++){
    		name = toLowerCase(list[i]);
        	if (endsWith(name, suffix)){
            	return list[i];
        	}
            if (endsWith(name, replace(suffix, ".tif", ".tiff"))){
            	return list[i];
        	}
    	}
    	return "";
	}
	
	
// Helper function to get the file names, works with backslash or forwardslash path separators
	function getFolderName(path){
    	 if (endsWith(path, "/")){
       	 	path = substring(path, 0, lengthOf(path)-1);
    	 }
    	if (endsWith(path, "\\")){
        	path = substring(path, 0, lengthOf(path)-1);
    	}
    	path = replace(path, "\\", "/");
    	parts = split(path, "/");
    	return parts[parts.length - 1];
	}

// Function to assign pseudocolor based on choice
	function applyColor(choice) {
   		if (choice == "Red")   run("Red");
    	else if (choice == "Green") run("Green");
    	else if (choice == "Blue")  run("Blue");
    	else if (choice == "Cyan")  run("Cyan");
	}


// Helper function to identify images to process, case insensitive
function containsChannelImages(dir){
    list = getFileList(dir);
    for (i = 0; i < list.length; i++){
        name = toLowerCase(list[i]);
        for (j = 1; j <= 4; j++){
            if (endsWith(name, "_ch" + j + ".tif") ||
                endsWith(name, "_ch" + j + ".tiff"))
                return true;
        }
    }
    return false;
}



// Batch processing uses recursive function to scan subfolders for images
if (Batch){

//Batch mode will open and process images without showing them
	setBatchMode(true);

// This helper function is only needed if batch mode is enabled
// Helper function to log missing files
	function joinArray(arr, sep) {
    	s = "";
    	for (k = 0; k < arr.length; k++) {
        	if (k > 0)
            	s = s + sep;
        		s = s + arr[k];
    	}
    	return s;
	 }



// Begin iterative process to batch process images

	// Step 1: Set directories
	inputDir = getDirectory("Select input folder");
	outputDir = getDirectory("Select output folder");
	print("Input Directory: " + inputDir);
	print("Output Directory: " + outputDir);

	// File for folders missing images that we want to stack
	logFile = outputDir + "skipped_folders_log.csv";

	if (!File.exists(logFile)) {
    	File.append("Folder,MissingChannels\n", logFile);
	}

	// Step 2: Start the recursive process
	
	// Open input directory
	processFolders(inputDir);


	// Scan subfolders for images, get list of folders with images
	function processFolders(dir){
    	list = getFileList(dir);
    	hasTiff = containsChannelImages(dir);


    // If the folder has images, process the folder
    if (hasTiff){
        print("Processing folder: " + dir);
        processOneFolder(dir);
   		}


    // Then recurse into subfolders
    for (i = 0; i < list.length; i++) {
        path = dir + list[i];
        if (File.isDirectory(path)) {
            processFolders(path);
            //Print function can be enabled for troubleshooting
            //print("Checking" + path);
            //print("Directory?" + File.isDirectory(path));
        	}
    	}
	}



	// Function to process each folder
	function processOneFolder(dir) {

    	folderName = getFolderName(dir);
    	savePath = outputDir + folderName + "_stack.tif";
// Print commands can be enabled for troubleshooting
	//print("folderName = " + folderName);
	//print("savePath = " + savePath);
		
		
		// Channels the user wants to stack
    	required = newArray(); 
    	// Channels that are missing from folder
    	missing  = newArray(); 

    // Make sure the required files are present in the folder
    for (i = 0; i < channels.length; i++) {

        if (choices[i] == "Do Not Stack")
            continue;

        suffix = "_" + channels[i] + ".tif";
        file = findFile(dir, suffix);

        required = Array.concat(required, channels[i]);

        if (file == "") {
            missing = Array.concat(missing, channels[i]);
        }
    }

    // If anything missing skip folder
    if (missing.length > 0) {
    	// Tell the user what folder is skipped and what's missing, both in the log, and in a saved file
        print("SKIPPING folder: " + folderName);
        print("  Missing channels: " + joinArray(missing, ", "));
    	File.append(folderName + "," + joinArray(missing, ";") + "\n", logFile);
        return;
    }

    // If required files are all present, start the process
    
    // Create a new array to use in line 236
    titles = newArray();

    for (i = 0; i < channels.length; i++) {
		// Open only the images the user wants to stack
        if (choices[i] == "Do Not Stack")
            continue;

        	suffix = "_" + channels[i] + ".tif";
        	file = findFile(dir, suffix);
        	open(dir + file);
        	
        	// Identify old images (RGB stack)
        	getDimensions(imageWidth, imageHeight, numChannels, numSlices, numFrames);
        	//print(numChannels);
        	// if channel_num == 3, image is an old image (RGB stack)
        	
			if (numChannels == 3) {
				// Process for old images (RGB stack)
				originalID = getImageID();
				run("RGB Color");
				run("16-bit");
				setOption("ScaleConversions", true);
				run("8-bit");
				newID = getImageID();
				selectImage(originalID);
				close();
				selectImage(newID);
			 }else {
				// Process for new images (RGB tiff)
        		run("16-bit"); 
				run("8-bit");
			 }
    		// Save the names of the open images to the array created in line 217
        	titles = Array.concat(titles, getTitle());
    }

// Enable the commands below for debugging, if stack order becomes an issue
	//for (i = 0; i < titles.length; i++){
    	//print(i + ": " + titles[i]);
	 //}
	 
	 
	//Find total number of images open (that will be stacked)
	n = nImages;
// Print function below can be enabled for troubleshooting if needed
	//print("Open images:" + n);
	
	// Create stack of all open images (use image names for channel names), then convert to hyperstack
	run("Images to Stack", "name=Stack title=[] use");
	// Stack order should default to ch1, ch2, ch3, ch4 with missing channels skippped (so if ch1 is not there, it would go 2, 3, 4
	// The number of channels should equal the number of images that were open when the process started
	run("Stack to Hyperstack...", "order=xyczt(default) channels=n slices=1 frames=1 display=Color");
	




	// Find total number of slices
	s = nSlices;
// Print function below can be enabled for troubleshooting if needed
	//print(s);
		
		
	// If somehow the number of images open before the stacking does not match the number of channels in the stack, throw an error message and let the user figure it out. 
	if (n != s) {
		// Open stack sorter so the person can change the stack order or add/remove images for their needs
		run("Stack Sorter");
		waitForUser("Error", "Somehow, the number of images in the stack does not match the number of images open. You should probably look into that");
		// If they hit cancel, the macro will stop.  If they hit "OK", the macro will continue. 
	 } 
		
		
	// Itterative function that will scroll through each channel, then apply the appropriate pseudocolor based on the function in line 92
		
		channelIndex = 1;

		for (i = 0; i < choices.length; i++) {

    		if (choices[i] == "Do Not Stack")
        		continue;

    			Stack.setChannel(channelIndex);
    			applyColor(choices[i]);

    			channelIndex++;
			}
		
		
		// If user selected to draw ROIs, open ROI manager, then wait for user
		if (ROIs){
			//This command shows the image, which is normally hidden in batch mode
			setBatchMode("exit and display");
			run("ROI Manager...");
			waitForUser("Draw Your ROI");
			// For some reason have to do these steps to make the MitoQC Counter macro happy now
			run("Add Selection...");
			roiManager("Add");
			// Save file according to save path
			saveAs("Tiff", savePath);
			if (Analysis){
				analyzeImage();
			}
			close();
    		roiManager("Delete");
			// Go back into batch mode to process the next image faster
			setBatchMode(true);
		 }else{
		 	// If ROI drawing is not required, file saved according to file path
		 	// Batch mode not turned off in this path to speed up processing
		 	saveAs("Tiff", savePath);
		 	if (Analysis){
				analyzeImage();
			}
		 	close();
			
	 	}

    	
    	// This is the process for 1 folder (image), it will move to the next folder and start this process over. 
	}


	
 } else{
 	
 	// If batch mode is not set, prompt user to open the directory containing the images they want to stack
 	inputDir = getDirectory("Select folder containing the files you wish to stack");
 	
 	// The nominclature sucks, but we are not batching the processing, but we are in batch mode so the image does not show up on the screen
 	setBatchMode(true);
 	
 	print("Processing Folder:" + inputDir);
 	processOnlyOneFolder(inputDir);
 	
 	// Function to process the folder
	function processOnlyOneFolder(inputDir) {

    	folderName = getFolderName(inputDir);
    	savePath = inputDir + folderName + "_stack.tif";
// Print commands can be enabled for troubleshooting
		//print("folderName = " + folderName);
		//print("savePath = " + savePath);
		
		
		// Channels the user wants to stack
    	required = newArray(); 
    	// Channels that are missing from folder
    	missing  = newArray(); 

    	// Make sure the required files are present in the folder
    	for (i = 0; i < channels.length; i++) {

        	if (choices[i] == "Do Not Stack")
            	continue;

        	suffix = "_" + channels[i] + ".tif";
        	file = findFile(inputDir, suffix);

        	required = Array.concat(required, channels[i]);

        	if (file == "") {
            	missing = Array.concat(missing, channels[i]);
        	}
    	 }

    	// If anything missing skip folder
    	if (missing.length > 0) {
    		// Tell the user what folder is skipped and what's missing, in log and dialog box, then macro stops
        	print("SKIPPING folder: " + folderName);
        	print("  Missing channels: " + joinArray(missing, ", "));
        	Dialog.create("Folder is missing images");
        	Dialog.addMessage("One or more of the channels you want to stack are missing from the specified folder");
        	Dialog.addMessage("See log entry for more information");
        	Dialog.show();
        	exit;
    	 }

    	// If required files are all present, start the process
    
    	// Create a new array to use in line 236
    	titles = newArray();
   
    	for (i = 0; i < channels.length; i++) {
			// Open only the images the user wants to stack
        	if (choices[i] == "Do Not Stack")
            	continue;

        		suffix = "_" + channels[i] + ".tif";
        		file = findFile(inputDir, suffix);
        		open(inputDir + file);
        		
        		// Identify old images (RGB stack)
        		getDimensions(imageWidth, imageHeight, numChannels, numSlices, numFrames);
        		//print(numChannels);
        		// if numChannels == 3, image is an old image (RGB stack)
        	
        
        		// Opening and initial conversions different for old images
				if (numChannels == 3) {
					// Process for old images (RGB stack)
					originalID = getImageID();
					run("RGB Color");
					run("16-bit");
					setOption("ScaleConversions", true);
					run("8-bit");
					newID = getImageID();
					selectImage(originalID);
					close();
					selectImage(newID);
				 }else {
					// Process for new images (RGB tiff)
        			run("16-bit"); 
					run("8-bit");
				 }
	
			// Save the names of the open images to the array created in line 217
        	titles = Array.concat(titles, getTitle());
     	 }
    	
	

// Enable the commands below for debugging, if stack order becomes an issue
		//for (i = 0; i < titles.length; i++){
    	//	print(i + ": " + titles[i]);
	 	//}
	 	
	 	
		//Find total number of images open (that will be stacked)
		n = nImages;
// Print function below can be enabled for troubleshooting if needed
		//print("Open images:" + n);
		
		// Create stack of all open images (use image names for channel names), then convert to hyperstack
		run("Images to Stack", "name=Stack title=[] use");
		// Stack order should default to ch1, ch2, ch3, ch4 with missing channels skippped (so if ch1 is not there, it would go 2, 3, 4
		// The number of channels should equal the number of images that were open when the process started
		run("Stack to Hyperstack...", "order=xyczt(default) channels=n slices=1 frames=1 display=Color");





		// Find total number of slices
		s = nSlices;
// Print function below can be enabled for troubleshooting if needed
		//print(s);
		
		
		// If somehow the number of images open before the stacking does not match the number of channels in the stack, throw an error message and let the user figure it out. 
		if (n != s) {
			// Open stack sorter so the person can change the stack order or add/remove images for their needs
			run("Stack Sorter");
			waitForUser("Error", "Somehow, the number of images in the stack does not match the number of images open. You should probably look into that");
			// If they hit cancel, the macro will stop.  If they hit "OK", the macro will continue. 
	 	 } 
		
		
		// Itterative function that will scroll through each channel, then apply the appropriate pseudocolor based on the function in line 92
		
		channelIndex = 1;

		for (i = 0; i < choices.length; i++) {

    		if (choices[i] == "Do Not Stack")
        		continue;

    			Stack.setChannel(channelIndex);
    			applyColor(choices[i]);

    			channelIndex++;
			 }
		
		
		// If user selected to draw ROIs, open ROI manager, then wait for user
		if (ROIs){
			//This command shows the image, which is normally hidden in batch mode
			setBatchMode("exit and display");
			run("ROI Manager...");
			waitForUser("Draw Your ROI");
			// For some reason have to do these steps to make the MitoQC Counter macro happy now
			run("Add Selection...");
			roiManager("Add");
			// Save file according to save path
			saveAs("Tiff", savePath);
			if (Analysis){
				analyzeImage();
				close(); 
			}
		 }else{
		 	// If ROI drawing is not required, file saved according to file path
		 	// Batch mode not turned off in this path to speed up processing
		 	saveAs("Tiff", savePath);
		 	if (Analysis){
				analyzeImage();
				close(); 
			}
			
	 	 }
 
 	  
 	}
 }
 
// I don't know if it's important, but turn off batch mode when done
setBatchMode(false);

// "Done" dialog box to tell user process is completed successfully
Dialog.create("Done");
Dialog.show();

