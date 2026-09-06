import Foundation
import AVFoundation
import ImageIO
import CoreVideo
guard CommandLine.arguments.count == 5, let fps=Int32(CommandLine.arguments[3]), let count=Int(CommandLine.arguments[4]), fps > 0, count > 0 else { fatalError("Usage: swift script/encode_preview.swift FRAMES_DIRECTORY OUTPUT.mp4 FPS FRAME_COUNT") }
let framesDirectory=CommandLine.arguments[1]
let output=URL(fileURLWithPath:CommandLine.arguments[2])
let writer=try AVAssetWriter(outputURL:output,fileType:.mp4)
let width=1280,height=800
let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:width,AVVideoHeightKey:height,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:3000000]])
let adapter=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32ARGB,kCVPixelBufferWidthKey as String:width,kCVPixelBufferHeightKey as String:height,kCVPixelBufferCGImageCompatibilityKey as String:true,kCVPixelBufferCGBitmapContextCompatibilityKey as String:true])
writer.add(input)
precondition(writer.startWriting());writer.startSession(atSourceTime:.zero)
for frame in 0..<count {
 while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval:0.002) }
 try autoreleasepool {
  let url=URL(fileURLWithPath:framesDirectory+String(format:"/frame%08d.png",frame))
  let source=CGImageSourceCreateWithURL(url as CFURL,nil)!
  let image=CGImageSourceCreateImageAtIndex(source,0,nil)!
  var buffer:CVPixelBuffer?
  precondition(CVPixelBufferPoolCreatePixelBuffer(nil,adapter.pixelBufferPool!,&buffer)==kCVReturnSuccess)
  CVPixelBufferLockBaseAddress(buffer!,[])
  let context=CGContext(data:CVPixelBufferGetBaseAddress(buffer!),width:width,height:height,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(buffer!),space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipFirst.rawValue)!
  context.interpolationQuality = .high
  context.draw(image,in:CGRect(x:0,y:0,width:width,height:height))
  CVPixelBufferUnlockBaseAddress(buffer!,[])
  if !adapter.append(buffer!,withPresentationTime:CMTime(value:Int64(frame),timescale:fps)) {throw writer.error!}
 }
}
input.markAsFinished()
let done=DispatchSemaphore(value:0)
writer.finishWriting {done.signal()}
done.wait()
print("VIDEO",writer.status == .completed ? "complete" : "failed",writer.error as Any)
