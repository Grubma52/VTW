import json2
import net.http
import os
import term
import time

struct Response {
  weather Weather @[json: current]
}

struct Weather {
  temperature          f32 @[json: temperature_2m]
  apparent_temperature f32
  humidity             int @[json: relative_humidity_2m]
  pressure             f32 @[json: pressure_msl]
  cloudiness           int @[json: cloud_cover]
  rain                 f32
  snow                 f32 @[json: snowfall]
  visibility           f32
}

struct Ip {
  lat f32
  lon f32
}

struct Menu {
  contents []string
  mut selected int
}

enum Dir {
  plus
  minus
}

fn get_weather() ![]string {
  ipresp := http.get('http://ip-api.com/json') or {
    return error('Location data not available right now.')
  }

  ip := json2.decode[Ip](ipresp.body) or {
    return error('Location data could not be encoded.')
  }

  url := 'https://api.open-meteo.com/v1/forecast?' +
    'latitude=${ip.lat}&longitude=${ip.lon}' +
    '&current=temperature_2m,relative_humidity_2m,' +
    'apparent_temperature,pressure_msl,surface_pressure,' +
    'cloud_cover,precipitation,rain,showers,snowfall,' +
    'weather_code,visibility' +
    '&timezone=auto'

  resp := http.get(url) or {
    return error('Weather data not available right now.')
  }

  weather := json2.decode[Response](resp.body) or {
    return error('Weather data could not be encoded.')
  }

  data := ['Temperature: ' + term.bright_yellow(weather.weather.temperature.str() + '°C'),
    'Apparent temperature: ' + term.bright_yellow(weather.weather.apparent_temperature.str() + '°C'),
           'Humidity: ' + term.bright_yellow(weather.weather.humidity.str() + '%'),
           'Pressure: ' + term.bright_yellow(weather.weather.pressure.str() + 'hPa'),
           'Cloudiness: ' + term.bright_yellow(weather.weather.cloudiness.str() + '%'),
           'Rain: ' + term.bright_yellow(weather.weather.rain.str() + 'mm'),
           'Snow: ' + term.bright_yellow(weather.weather.snow.str() + 'cm'),
           'Visibility: ' + term.bright_yellow(weather.weather.visibility.str() + 'm')]

  return data
}

fn (mut menu Menu) cicle(dir Dir) {
  match dir {
    .plus { menu.selected += 1 }
    .minus { menu.selected -= 1 }
  }

  if menu.selected >= menu.contents.len {
    menu.selected = 0
  } else if menu.selected < 0 {
    menu.selected = menu.contents.len - 1
  }

  print('\r')
  term.erase_line_clear()
  print(term.blue('<- '))
  print(menu.contents[menu.selected])
  print(term.blue(' ->'))
}

fn main() {
 	os.signal_opt(.int, fn (_ os.Signal) {
    print('\r')
    term.erase_line_clear()
    print(term.red("Press 'q' to exit!"))
	}) or { panic(err) }

  user := os.loginname() or { 'Unknown User' }

  println('----------------')
  println(term.bold('Hello, ${user}!'))
  print('\n')

  println('The current time and date: ')
  print(term.bright_green(time.now().custom_format('dddd')))
  print(', ')
  print(term.bright_blue(time.now().custom_format('DD/MM/YYYY')))
  print(', ')
  println(term.bright_red(time.now().custom_format('HH:mm:ss')))
  print('\n')

  println('Weather stats: ')
  print(term.yellow('Loading ...'))

  params := term.KeyPressedParams{true, false}
  pos := get_weather() or { eprint(err); exit(1) }
  mut opt := Menu{pos, 0}

 	term.hide_cursor()
	defer { term.show_cursor(); term.cursor_up(9); term.erase_display('0') }

	print('\r')
	term.erase_line_clear()
	print(term.blue('<- '))
  print(opt.contents[0])
  print(term.blue(' ->'))
  for {
    match term.key_pressed(params) {
      113 { return }
      4479771 { opt.cicle(Dir.minus) }
      4414235 { opt.cicle(Dir.plus) }
    }
  }
}
