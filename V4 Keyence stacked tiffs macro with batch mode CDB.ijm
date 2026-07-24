// New macro for making stacked TIFF files
// This is for when the file is a single pane RGB TIFF image, rather than a 3 channel RGB stack
// This macro has been updated to include a batch mode
// Batch mode scans through subfolders, searching for image names ending with CH1, CH2, CH3, or CH4, then stacks the ones the user wants and pseudocolors them
// Made by Calvin Brooks
// Started development 4/22/26
// Version notes available at the end of the macro
// This macro does contain some AI generated code
// Note: this macro does not work for Z stack or time series images (yet)



// Instructions and user inputs
Dialog.create("Read Me");
Dialog.addMessage("This is for when the file is a single pane RGB image, rather than a 3 channel RGB stack");
Dialog.addMessage("This macro assumes that the image file names end with _CH1, _CH2, _CH3, or _CH4");
Dialog.addMessage("Batch mode works through subfolders, select the highest order folder");
Dialog.addCheckbox("Batch Mode:", false);
Dialog.addCheckbox("Draw ROIs now", false);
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
CH1 = Dialog.getChoice();
CH2 = Dialog.getChoice();
CH3 = Dialog.getChoice();
CH4 = Dialog.getChoice();


// This one is used to define which images to open
channels = newArray("CH1", "CH2", "CH3", "CH4");

// This one takes the defined user inputs and combines them to a single series
choices  = newArray(CH1, CH2, CH3, CH4);



// These helper functions are necessary whether batch mode is enabled or not:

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
		
		// Open each file and convert to 16 bit
        open(dir + file);
        run("16-bit");
        
		// Have to go to 8 bit to preserve fluorescence intensity
		run("8-bit");
	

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
	run("Images to Stack", "use");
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
			close();
    		roiManager("Delete");
			// Go back into batch mode to process the next image faster
			setBatchMode(true);
		 }else{
		 	// If ROI drawing is not required, file saved according to file path
		 	// Batch mode not turned off in this path to speed up processing
		 	saveAs("Tiff", savePath);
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
    
    	// Create a new array to use in line 396
    	titles = newArray();

    	for (i = 0; i < channels.length; i++) {
			// Open only the images the user wants to stack
        	if (choices[i] == "Do Not Stack")
            	continue;

        	suffix = "_" + channels[i] + ".tif";
        	file = findFile(inputDir, suffix);
		
			// Open each file and convert to 16 bit
        	open(inputDir + file);
        	run("16-bit");
        
			// Have to go to 8 bit to recover fluorescence intensity
			run("8-bit");
			

			// Save the names of the open images to the array created in line 377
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
		 }else{
		 	// If ROI drawing is not required, file saved according to file path
		 	// Batch mode not turned off in this path to speed up processing
		 	saveAs("Tiff", savePath);
			
	 	 }
 
 	  
 	}
 }
 
// I don't know if it's important, but turn off batch mode when done
setBatchMode(false);

// "Done" dialog box to tell user process is completed successfully
Dialog.create("Done");
Dialog.show();


// Version 1 of the macro relied on the user to open the images, and pseudocolor choices were based on the number of images in the stack and my typical channel assignments.  Macro also allowed user to set ROIs while stacking or not.
// Version 2 added batch processing, pseudocolor choices and stacking based on user specification.  non-batch processing updated to apply color choices based on user input
// Version 3 updated to work on Windows.  
//// Path separator for MacOS (Unix) is "/" while the path separator for windows is "\". Updated file name function to treat "\" as "/".  
////// Maybe improvements to this code could be made with the File.separator, or File.pathseparator commands, it could get rid of some code, but for right now it's working
//// The code checked for the presence of the files to be stacked by checking for the presence of a channel 1 image, if no channel 1 image was detected, it would skip the folder
////// I have no clue how this worked on the mac, but it did, even when no channel 1 image was present
////// Code was changed so it checked for the presence of any channel imaqge
//// On Windows, the stack order is always based on the order the windows were opened, leading to the stack being out of order on manual mode
////// Batch mode not affected because it already opens the images in the correct order
////// On MacOS, the channels always stacked in order
////// Code for non-batch was updated so that the user specifies the folder, and the images are opened automatically in the proper order and stacked
////// Basically, it's a copy of the "processOneFolder" function from batch mode, but without the functions to scan any subfolders
////// non-batch code now automatically saves stacked image into the same folder as the individual images
////// Also, since only one folder is processed, the log for missing files is removed, if missing files are detected, it will let the user know in the log
////// After logging missing files in non-batch, warning message generated for user, and after acknowledgement the macro aborts
// Version 4 changed the conversion order
//// Previous versions converted images to 16 bit on opening, then did the 8 bit and back thing after stacking
//// The image is dimmed when going from RGB to 16 bit greyscale, converting to 8 bit makes the image brighter
////// I was converting back to 16 bit for analysis, but this actually doesn't change the fluorescence values
//// When the conversions are done after stacking, the fluorescense values ended up lower than if the image was converted to 8 bit before stacking
////// I don't know why this is
//// To remedy this, the conversion to 8 bit is done for each individual image after opening and before stacking
//// Also, since the conversion back to 16 bit doesn't change the fluorescece, and 16 bit does not change any downstream processes
////// I decided to not convert images back to 16 bit after converting them to 8 bit


	
 