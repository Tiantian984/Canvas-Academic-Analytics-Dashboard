require 'sinatra'
require 'json'
require 'dotenv/load'
require 'fileutils'

require_relative 'lib/carmen_client'
require_relative 'lib/data_processor'
require_relative 'lib/gradesASearch'

# Determine frontend directory
CANDIDATE_DIRS = [
  ENV['FRONTEND_DIR'],
  'public', 'frontend', 'www', 'ui', 'output', '.', 'lib'
].compact

FRONTEND_DIR =
  CANDIDATE_DIRS.find { |d| d && File.exist?(File.expand_path(File.join(d, 'index.html'), __dir__)) } ||
  File.expand_path('.', __dir__)
  puts " FRONTEND_DIR resolved to: #{FRONTEND_DIR}"

set :public_folder, File.expand_path(FRONTEND_DIR, __dir__)
set :static, true
set :bind,  '0.0.0.0'
set :port,  4567

TOKEN = ENV['CANVAS_TOKEN']

helpers do
  def json_ok(obj, status: 200)
    content_type :json
    halt status, JSON.pretty_generate(obj)
  end

  def json_err(message, detail: nil, status: 500)
    payload = { error: message }
    payload[:detail] = detail if detail
    json_ok(payload, status: status)
  end

  def ensure_token!
    json_err("CANVAS_TOKEN not loaded. Please check your .env") if TOKEN.to_s.strip.empty?
  end

  def send_asset(name, mime = nil)
    paths = [
      File.join(settings.public_folder, name),
      File.join(File.expand_path('.', __dir__), name)
    ]
    path = paths.find { |p| File.exist?(p) }
    halt 404, "Not found: #{name}" unless path
    content_type mime if mime
    send_file path
  end
    # Build courses archive 
  def build_courses_archive(rounding: 1)
    client = CarmenClient.new(TOKEN)

    # Prefer the new method 
    courses =
      if client.respond_to?(:get_current_courses_with_scores)
        client.get_current_courses_with_scores(nil)  # pass "AU25"/"SP25" to filter if desired
      else
        client.get_current_courses(nil)
      end

    courses = [] unless courses.is_a?(Array)
    # revised1 for course filter
    courses = courses.select { |c| c['name'].to_s.include?('AU25') }

    return { summary: { total_courses: 0, avg_score: nil, avg_gpa: nil }, terms: [] } if courses.empty?

    Processor.build_archive(courses, term_id_map: {}, rounding: rounding)
  end
end

before { cache_control :no_store }

#HTML
get '/' do send_asset 'index.html', 'text/html' end 
get '/index' do  send_asset 'index.html', 'text/html'  end 


get '/styles.css' do
  cache_control :no_store, :no_cache, :must_revalidate, max_age: 0
  headers 'Pragma' => 'no-cache', 'Expires' => '0'
  send_asset 'styles.css', 'text/css'
end

get '/app.js' do
  send_asset 'app.js', 'application/javascript'
end

# API
get '/api/summary' do
  ensure_token!
  begin
    archive = build_courses_archive
    json_ok(archive[:summary])
  rescue => e
    json_err("summary failed", detail: e.message)
  end
end

get '/api/terms' do
  ensure_token!
  begin
    archive = build_courses_archive
    json_ok(archive[:terms])
  rescue => e
    json_err("terms failed", detail: e.message)
  end
end

# revise1-2/4 for fetching assignments
get '/api/assignments' do
  ensure_token!
  course_id = params['course_id'].to_i
  json_err("Missing course_id", status: 400) if course_id.to_s.strip.empty?

  begin
    client = CarmenClient.new(TOKEN)

    course = client.get_course(course_id)
    assignments_raw = client.get_assignments(course_id)
    # debugg
    puts JSON.pretty_generate(assignments_raw.first) if assignments_raw.is_a?(Array) && !assignments_raw.empty?
    # debugg
    puts " assignments_raw: #{assignments_raw.inspect}"
    # fetch key info for course-assignment page
    assignments = assignments_raw.map do |a|
    {
      id: a['id'],  # add
      name: a['name'],
      score: a.dig('submission', 'score') || nil,
      out_of: a['points_possible'],
      status: a.dig('submission', 'workflow_state') || 'unsubmitted',
      html_url: a['html_url']  # add
    }
  end

    json_ok({
      course_id: course_id,
      course_name: course['name'],
      assignments: assignments
    })
  rescue => e
    json_err("Failed to fetch assignments", detail: e.message)
  end
end

get '/api/search' do
  ensure_token!
  q = params['q'].to_s.strip
  json_err("Missing query param q", status: 400) if q.empty?

  tool = GradesASearch.new(TOKEN)
  results = tool.search_courses(q)
  json_ok({ count: results.size, results: results })
end

get '/api/export_pdf' do
  ensure_token!

  begin
    require 'fileutils' # make sure it's loaded
    tool = GradesASearch.new(TOKEN)

    output_dir = File.join(settings.public_folder, 'output')
    FileUtils.mkdir_p(output_dir)

    path  = tool.export_transcript_pdf(output_dir, days: 365, rounding: 1)
    url   = "#{request.base_url}/output/#{File.basename(path)}"

    json_ok({ message: "Transcript generated successfully.", download_url: url })
  rescue LoadError => e
    json_ok({ error: "Missing Ruby gem", detail: e.message, hint: "gem install prawn" }, status: 500)
  rescue StandardError => e
    # echo first few frames to help pinpoint the line
    json_ok({ error: "Failed to generate transcript",
              detail: e.message,
              backtrace: (e.backtrace || [])[0,3] }, status: 500)
  end
end

# provide PDF
get '/output/*' do |p|
  path = File.join(settings.public_folder, 'output', p)
  halt 404, "Not found" unless File.exist?(path)
  send_file path
end

get '/healthz' do  "ok"  end
