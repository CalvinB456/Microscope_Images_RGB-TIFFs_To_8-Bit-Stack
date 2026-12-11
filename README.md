# Keyence Microscope Image Processing
FIJI (ImageJ) macro to convert images from the Keyence microscope into a usable format for analysis

Version 4

-----------
PURPOSE:

    This macro is designed to convert images that were taken on a Keyence BZ-series fluorescence microscope

    In older versions of the Keyence BZ-X software, each channel is saved as a separate TIFF file, but the file is written as an RGB stack
        Meaning: when opened with ImageJ, each image is a 3 channel stack labelled "Red", "Green", and "Blue" despite the fact that each image consists of a single color

    In newer versions of the BZ-X software, each channel is saved as a separate TIFF file, but the file type is a single pane RGB image
        Meaning: when opened with ImageJ, each image is a single image (not a stack), and the image says RGB in the top left corner

    This macro works both for older images and newer images, it will automatically identify the image type, and in batch mode it can convert both types of images in the same run
    This macro takes the input images for your different channels, and converts them into one 8 bit hyperstack TIFF with pseudocolor channels as assigned by the user.  This format is easier to view and can be used for any downstream image analysis

-------------------
USE:

Install and Run:  

    ImageJ Version: This macro was written for FIJI version 2.14.0/1.54f on mac
      -Tested up to Mac FIJI 2.16.0/1.54p
      -Tested up to Windows FIJI 2.16.0/1.54p
    Functionality cannot be garunteed in base ImageJ
      -I am not sure if anything in this macro requires FIJI plugins

    To run this macro: simply drag and drop the .ijm file into the FIJI toolbar, it will open in the macro editor window, then hit "Run" at the bottom of the window



Image preparation: 
    See above about input image information

    Organize the data so that each image has its own folder (named with the image name), with the individual channel TIFFs saved together in that folder.

        Example:
        Experiment/
        ├── Image_001/
        │   ├── Image_001_CH1.tif
        │   ├── Image_001_CH2.tif
        │   ├── Image_001_CH3.tif
        │   └── Image_001_CH4.tif
        ├── Image_002/
        │   ├── Image_002_CH2.tif
        │   └── Image_002_CH3.tif
        └── Image_003/
            ├── Image_003_CH1.tif
            └── Image_003_CH4.tif

    The Keyence microscope automatically names the different channels so they end with "_CH#.tif"
    This macro assumes that naming convention is true, it is case insensitive and works with tif and tiff, so _ch#.TIFF works as well, but the file name MUST end with _CH#.tif to be recognized
    Other files in the folder (such as an overlay image) are ignored by the macro, but if you save multiple images in the same folder, the macro will only recognize the first ones with the matching file suffix, which is why each image must have its own folder
        When saving images using the Keyence BZ-X Viewer, the "Group Folder" parameter is what this macro will use to identify images, rather than the "Prefix" parameter

    The images are saved with the name of the folder they were in, followed by "_Stack" This is why the folder must be named for the image




Parameters:
    Upon hitting run, a dialog box will appear

  
    Batch Mode:
    If batch mode box is checked, upon hitting "OK":
        -User will be prompted to set an input directory, this should be the highest level folder that contains all the images to be processed
        -User will be prompted to set an output directory, this single location is where all the images will be saved after processing
        -Once directories are set: 
            -The macro will scan through all subfolders in the input directory
            -identify the folders containing the images with the suffix "_CH#.tif"
            -each of those folders will be processed
    If the box is not checked: 
        -User will only be prompted for the folder that contains the images
        -Only that folder is processed
        -The resulting image is saved in the same folder  
        -It only processes one image at a time
    
    Draw ROIs now:
    If this box is checked:
        -Macro will pause after stacking and coloring each image
        -The image will appear on screen, and the ROI manager will open
        -User will be prompted to draw their ROI(s) on the image
        -User can use any tool to do that
        -Once finished, hitting "OK" will continue the process
        -ROI(s) will be added to the ROI manager and saved as an overlay on the image
        -In batch mode, the image will be saved and closed and the processing of the next image will begin
        -If not in batch mode, the macro will save the image but will not close it
    If the box is not checked: 
        -In batch mode: 
          -Image will be saved without being shown on screen
          -Macro will start on the next image
        -In single image mode
          -Image will be saved automatically
          -Image will be left on screen when macro ends

    Choose Which Channels to Merge:
    Each dropdown represents a different channel
        Macro works for 4 channels max (designed for BZ-x710)
        4 color options for user to choose from
        If "Do Not Stack" is chosen, that channel is ignored if it is present


General workflow:

Image identification:
    Images are identified by the suffix "_CH#.tif"
    Folder(s) are scanned for any image with that pattern, once identified, folder(s) are added to list to process
    Once all folders scanned, identified folders are processed in order

For each identified Folder:
    Opening images you want to stack:
        Based on user input, channels not set to "Do Not Stack" are ignored
        If one of the needed images is missing, user is notified in a log file with the name of the folder and the missing images
        Images to stack are opened, converted to 16 bit, then 8 bit
    Images converted to a stack, then a hyperstack
    Pseudocolor choices applied using function
    If the user selected to draw the ROIs, that is prompted
    Then the image is saved as described above
Process repeats until all identified folders have been processed
    

--------------
KNOWN LIMITATIONS:

This macro will not work if any other images are open in ImageJ, make sure you close all images before running this macro
    A future version of this macro will close all images automatically when starting this macro

In batch mode, images are saved to a specified output folder, not saved to the folder they came from
    This was done to simplify downstream image analysis, as iterative processes from a single folder are much simpler and much more common

Images are saved with the folder name rather than the prefix of the file name
    In the Keyence BZ-X software, users can specify a group folder and a prefix for the image file name
    Instead of changing both for each image, the group folder is the easier parameter to change
    This does mean each image needs its own folder, and the folder must have a unique name
    I normally have a number assigned to the slide, and have a number for each image, so both numbers are in the folder name:

        So these images:
        Experiment/
        ├── Slide_1_Image_1/
        │   ├── Image_001_CH1.tif
        │   ├── Image_001_CH2.tif
        │   ├── Image_001_CH3.tif
        │   └── Image_001_CH4.tif
        ├── Slide_1_Image_2/
        │   ├── Image_002_CH2.tif
        │   └── Image_002_CH3.tif
        └── Slide_2_Image_1/
            ├── Image_003_CH1.tif
            └── Image_003_CH4.tif
        
        End up being saved as:
        Experiment/
        ├── Slide_1_Image_1_Stack.TIFF
        ├── Slide_1_Image_2_Stack.TIFF
        └── Slide_2_Image_1_Stack.TIFF

This macro only works for 4 channels
    The newest version of the Keyence BZ microscope can image on more channels, but older scopes were limited to 4 channels
    A future version could add additional channels, but that is a low priority unless I get a new microscope

This macro only has 4 color options
    Color options chosen based on the most common channels imaged
    More color options would be easy to implement
    Pseudocolor can also be changed at any time outside of the macro

This macro does not work for Z-stack or time series images
    I don't know how Keyence saves these images, so I don't know if the macro could still stack the channels but would do so separately for each slice or if the process would be completely thrown off
    Compatability with Z-stack or time series images is a low priority


------------
Version History:

Started development 4/22/26

Version 1: (April 2026)
    No batch mode, user must open images
    Pseudocolor assignments hard coded based on the number of images open and my typical needs
    ROI drawing integrated at this time

Version 2: (May 2026)
    Added batch processing
    Gave user choice on whether to stack as a well as pseudocolor assignments

Version 3: (June 2026)
    Updated code to work on Windows
        Path separator issue resolved
        Code that checks for the images we want was updated
        Non-batch processing was changed to resolve stack-order issue

Version 4: (July 2026)
    All conversions done before stacking
        Previous versions converted to 16 bit, then stacked, then converted to 8 bit
        This version converts to 16 bit, then 8 bit, then stacks
        For some reason, when done the latter way the fluorescence intensity is lessened
    First version published on GitHub
    ReadMe written
    Version notes removed from code

Version 5: (December 2026)
    Macro updated to work with old images
        With old images, some additional steps are needed after opening the images
        Macro automatically identifies old images and processes accordingly
        Added ability to process old and new images in the same batch

