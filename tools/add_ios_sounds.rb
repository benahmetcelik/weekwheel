# Adds the reminder chimes (ios/Runner/Sounds/*.wav) to the Runner target's bundle resources (idempotent).
# GEM_HOME=/Volumes/MacSSD/Developer/gems ruby tools/add_ios_sounds.rb
require 'xcodeproj'
path = File.expand_path('../ios/Runner.xcodeproj', __dir__)
proj = Xcodeproj::Project.open(path)
runner = proj.targets.find { |t| t.name == 'Runner' }
grp = proj.main_group['Runner']['Sounds'] || proj.main_group['Runner'].new_group('Sounds', 'Sounds')
Dir[File.expand_path('../ios/Runner/Sounds/*.wav', __dir__)].sort.each do |f|
  name = File.basename(f)
  next if grp.files.any? { |r| r.path == name }
  ref = grp.new_file(name)
  runner.resources_build_phase.add_file_reference(ref)
end
proj.save
